import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/glpi_models.dart';
import 'app_secret_store.dart';
import 'last_login_service.dart';
import 'performance_metrics.dart';

class GlpiApiException implements Exception {
  const GlpiApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class GlpiSearchPage {
  const GlpiSearchPage({required this.rows, required this.totalCount});

  final List<Map<String, dynamic>> rows;
  final int? totalCount;
}

class GlpiApiService {
  GlpiApiService._();

  static final GlpiApiService instance = GlpiApiService._();

  static const String _configKey = 'glpi_config';
  static const String _appTokenSecretKey = 'glpi.app_token';
  static const String _userTokenSecretKey = 'glpi.user_token';
  final http.Client _client = http.Client();
  final ValueNotifier<GlpiConfig> config = ValueNotifier(GlpiConfig.defaults());
  final ValueNotifier<GlpiSession?> session = ValueNotifier(null);

  Future<void> loadConfig() async {
    final preferences = await SharedPreferences.getInstance();
    final storedJson = preferences.getString(_configKey);
    Map<String, dynamic> decoded = const <String, dynamic>{};
    if (storedJson != null && storedJson.isNotEmpty) {
      final raw = jsonDecode(storedJson);
      if (raw is Map) decoded = Map<String, dynamic>.from(raw);
    }
    final stored = decoded.isEmpty
        ? GlpiConfig.defaults()
        : GlpiConfig.fromJson(decoded);
    final appToken = await AppSecretStore.readWithMigration(
      secureKey: _appTokenSecretKey,
      legacyValue: stored.appToken,
      fallback: GlpiConfig.defaults().appToken,
      deleteLegacy: () async {
        decoded.remove('appToken');
      },
    );
    final userToken = await AppSecretStore.readWithMigration(
      secureKey: _userTokenSecretKey,
      legacyValue: stored.userToken,
      fallback: GlpiConfig.defaults().userToken,
      deleteLegacy: () async {
        decoded.remove('userToken');
      },
    );
    config.value = stored.copyWith(appToken: appToken, userToken: userToken);
    await preferences.setString(
      _configKey,
      jsonEncode(config.value.toNonSensitiveJson()),
    );
  }

  Future<void> saveConfig(GlpiConfig newConfig) async {
    config.value = newConfig;
    await AppSecretStore.instance.write(_appTokenSecretKey, newConfig.appToken);
    await AppSecretStore.instance.write(
      _userTokenSecretKey,
      newConfig.userToken,
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _configKey,
      jsonEncode(newConfig.toNonSensitiveJson()),
    );
  }

  Future<GlpiSession> connectWithServiceToken({
    GlpiConfig? nextConfig,
    bool persistConfig = true,
  }) async {
    final workingConfig = nextConfig ?? config.value;
    if (!workingConfig.isComplete) {
      throw const GlpiApiException(
        'Completa servidor, user token y app token para abrir sesion.',
      );
    }

    final resolvedApiUrl = await _discoverApiUrl(workingConfig);
    final sessionPayload = await _performRequest(
      method: 'GET',
      url: '$resolvedApiUrl/initSession?get_full_session=true',
      configOverride: workingConfig,
      authorizationHeader: 'user_token ${workingConfig.userToken}',
      allowWithoutSession: true,
    );

    final builtSession = _buildSession(
      apiUrl: resolvedApiUrl,
      sessionPayload: sessionPayload,
      authMode: GlpiAuthMode.serviceToken,
    );

    session.value = builtSession;
    final updatedConfig = workingConfig.copyWith(
      serverUrl: resolvedApiUrl,
      entityId: builtSession.activeEntityId,
      lastLoginName: builtSession.loginName,
    );
    if (persistConfig) {
      await saveConfig(updatedConfig);
    } else {
      config.value = updatedConfig;
    }
    await const LastLoginService().record(DateTime.now());

    if (workingConfig.entityId != null &&
        workingConfig.entityId != builtSession.activeEntityId) {
      try {
        await switchEntity(workingConfig.entityId!);
        return session.value ?? builtSession;
      } catch (_) {
        // Ignoramos error en el auto-switch para no bloquear el login.
      }
    }

    return builtSession;
  }

  Future<GlpiSession> connectWithCredentials({
    required String serverUrl,
    required String login,
    required String password,
  }) async {
    final workingConfig = config.value.copyWith(
      serverUrl: serverUrl.trim(),
      lastLoginName: login.trim(),
    );
    if (workingConfig.appToken.trim().isEmpty) {
      throw const GlpiApiException('Falta el App-Token de GLPI.');
    }

    final basicAuth = base64Encode(
      utf8.encode('${login.trim()}:${password.trim()}'),
    );

    try {
      GlpiApiException? lastError;
      String? resolvedApiUrl;
      dynamic sessionPayload;

      for (final candidate in _buildApiCandidates(workingConfig.serverUrl)) {
        try {
          final payload = await _performRequest(
            method: 'GET',
            url: '$candidate/initSession?get_full_session=true',
            configOverride: workingConfig,
            authorizationHeader: 'Basic $basicAuth',
            allowWithoutSession: true,
          );
          final token = _extractSessionToken(payload);
          if (token.isNotEmpty) {
            resolvedApiUrl = candidate;
            sessionPayload = payload;
            break;
          }
        } on GlpiApiException catch (error) {
          lastError = error;
          if ((error.statusCode == 401 || error.statusCode == 400) &&
              candidate.toLowerCase().contains('/apirest.php')) {
            // La API moderna tambien responde 401, pero este login usa
            // Legacy REST y debe seguir intentando hasta /apirest.php.
            break;
          }
        }
      }

      if (resolvedApiUrl == null || sessionPayload == null) {
        throw lastError ??
            const GlpiApiException(
              'No fue posible abrir sesion con las credenciales proporcionadas.',
            );
      }

      final builtSession = _buildSession(
        apiUrl: resolvedApiUrl,
        sessionPayload: sessionPayload,
        authMode: GlpiAuthMode.credentials,
      );
      session.value = builtSession;
      await saveConfig(
        workingConfig.copyWith(
          serverUrl: resolvedApiUrl,
          entityId: builtSession.activeEntityId,
          lastLoginName: builtSession.loginName,
        ),
      );
      await const LastLoginService().record(DateTime.now());

      if (workingConfig.entityId != null &&
          workingConfig.entityId != builtSession.activeEntityId) {
        try {
          await switchEntity(workingConfig.entityId!);
          return session.value ?? builtSession;
        } catch (_) {
          // Ignoramos error en el auto-switch.
        }
      }

      return builtSession;
    } on GlpiApiException catch (error) {
      if (error.statusCode == 400 || error.statusCode == 401) {
        throw const GlpiApiException(
          'No fue posible iniciar sesion. Verifica usuario, contrasena y configuracion del servidor.',
        );
      }
      rethrow;
    }
  }

  Future<void> disconnect() async {
    final currentSession = session.value;
    if (currentSession != null) {
      try {
        await _performRequest(
          method: 'GET',
          url: '${currentSession.apiUrl}/killSession',
        );
      } catch (_) {
        // Ignoramos errores al cerrar sesion expirada.
      }
    }
    session.value = null;
  }

  Future<List<Map<String, dynamic>>> listItems(
    String itemType, {
    int start = 0,
    int end = 199,
    Map<String, dynamic>? params,
    bool expandDropdowns = true,
  }) async {
    String queryParams = 'range=$start-$end';
    if (expandDropdowns) {
      queryParams += '&expand_dropdowns=true';
    }
    if (params != null) {
      params.forEach((key, value) {
        queryParams += '&$key=$value';
      });
    }

    final response = await _performRequest(
      method: 'GET',
      url: '$_sessionApiUrl/$itemType/?$queryParams',
    );
    if (response is Map<String, dynamic> && response['value'] is List) {
      return (response['value'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    if (response is List) {
      return response
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    if (response is Map<String, dynamic> && response['data'] is List) {
      return (response['data'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return const [];
  }

  /// Usa el endpoint /search/ que es 3-10x más rápido que listItems.
  /// Las claves numéricas del search se convierten a nombres de campo estándar.
  Future<List<Map<String, dynamic>>> listItemsViaSearch(
    String itemType, {
    int start = 0,
    int end = 199,
  }) async {
    final response = await _performRequest(
      method: 'GET',
      url: '$_sessionApiUrl/search/$itemType/?range=$start-$end',
    );

    if (response is Map<String, dynamic> && response['data'] is List) {
      return (response['data'] as List).whereType<Map>().map((item) {
        final map = Map<String, dynamic>.from(item);
        return {
          'id': map['2'],
          'name': map['1']?.toString() ?? '',
          'serial': map['4']?.toString() ?? '',
          'otherserial': map['5']?.toString() ?? '',
          'locations_id': map['7'],
          'states_id': map['9'],
          'users_id': map['14'],
          'users_id_dropdown': map['141']?.toString() ?? '',
          'locations_id_dropdown': map['71']?.toString() ?? '',
          'states_id_dropdown': map['91']?.toString() ?? '',
          '_appItemType': itemType,
          '_rawSearch': map,
        };
      }).toList();
    }
    return const [];
  }

  Future<List<Map<String, dynamic>>> searchItemsByCriteria(
    String itemType, {
    required int fieldId,
    required String value,
    String searchType = 'contains',
    int start = 0,
    int end = 49,
    List<int> forcedDisplay = const [],
  }) async {
    final page = await searchItemsPage(
      itemType,
      fieldId: fieldId,
      value: value,
      searchType: searchType,
      start: start,
      end: end,
      forcedDisplay: forcedDisplay,
    );
    return page.rows;
  }

  Future<GlpiSearchPage> searchItemsPage(
    String itemType, {
    int? fieldId,
    List<int> fieldIds = const [],
    String value = '',
    String searchType = 'contains',
    int start = 0,
    int end = 49,
    List<int> forcedDisplay = const [],
  }) async {
    final displayQuery = forcedDisplay
        .asMap()
        .entries
        .map((entry) => '&forcedisplay[${entry.key}]=${entry.value}')
        .join();
    final criteriaFields = fieldIds.isNotEmpty
        ? fieldIds
        : fieldId == null
        ? const <int>[]
        : <int>[fieldId];
    final encodedValue = Uri.encodeQueryComponent(value);
    final criteriaQuery = criteriaFields.asMap().entries.map((entry) {
      final index = entry.key;
      return '${index == 0 ? '' : '&criteria[$index][link]=OR'}'
          '&criteria[$index][field]=${entry.value}'
          '&criteria[$index][searchtype]=$searchType'
          '&criteria[$index][value]=$encodedValue';
    }).join();
    final response = await _performRequest(
      method: 'GET',
      url:
          '$_sessionApiUrl/search/$itemType?range=$start-$end&expand_dropdowns=true$criteriaQuery$displayQuery',
    );

    if (response is Map<String, dynamic> && response['data'] is List) {
      final rows = (response['data'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      return GlpiSearchPage(
        rows: rows,
        totalCount: _tryParseInt(response['totalcount']),
      );
    }
    return const GlpiSearchPage(rows: [], totalCount: null);
  }

  Future<Map<String, dynamic>> getItem(
    String itemType,
    int id, {
    bool expandDropdowns = true,
  }) async {
    final expand = expandDropdowns ? '?expand_dropdowns=true' : '';
    final response = await _performRequest(
      method: 'GET',
      url: '$_sessionApiUrl/$itemType/$id$expand',
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }
    throw GlpiApiException(
      'GLPI devolvio una respuesta inesperada al leer $itemType/$id.',
    );
  }

  Future<List<Map<String, dynamic>>> getChildItems({
    required String itemType,
    required int id,
    required String relation,
    int? start,
    int? end,
    bool expandDropdowns = true,
  }) async {
    final range = start == null || end == null ? '' : '&range=$start-$end';
    final expand = expandDropdowns ? 'expand_dropdowns=true' : '';
    final separator = expand.isEmpty ? (range.isEmpty ? '' : '?') : '?';
    final normalizedRange = expand.isEmpty && range.startsWith('&')
        ? range.substring(1)
        : range;
    final response = await _performRequest(
      method: 'GET',
      url:
          '$_sessionApiUrl/$itemType/$id/$relation/$separator$expand$normalizedRange',
    );
    if (response is List) {
      return response
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    if (response is Map<String, dynamic> && response['value'] is List) {
      return (response['value'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return const [];
  }

  Future<bool> isGlpiReachable() async {
    if (session.value == null) return false;
    try {
      await _performRequest(
        method: 'GET',
        url: '$_sessionApiUrl/getActiveProfile',
      ).timeout(const Duration(seconds: 8));
      return true;
    } on Object {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getMultipleItems(
    String itemType,
    Iterable<int> ids,
  ) async {
    final uniqueIds = ids.where((id) => id > 0).toSet().toList();
    if (uniqueIds.isEmpty) return const [];
    final results = <Map<String, dynamic>>[];
    for (var offset = 0; offset < uniqueIds.length; offset += 50) {
      final chunk = uniqueIds.skip(offset).take(50).toList();
      final query = chunk
          .asMap()
          .entries
          .map((entry) {
            return 'items[${entry.key}][itemtype]=$itemType&items[${entry.key}][items_id]=${entry.value}';
          })
          .join('&');
      final response = await _performRequest(
        method: 'GET',
        url: '$_sessionApiUrl/getMultipleItems?$query&expand_dropdowns=true',
      );
      if (response is List) {
        results.addAll(
          response.whereType<Map>().map(Map<String, dynamic>.from),
        );
      }
    }
    return results;
  }

  Future<int> createItem(String itemType, Map<String, dynamic> input) async {
    final response = await _performRequest(
      method: 'POST',
      url: '$_sessionApiUrl/$itemType/',
      body: {'input': input},
    );
    return _extractMutationId(response);
  }

  Future<void> updateItem(
    String itemType,
    int id,
    Map<String, dynamic> input,
  ) async {
    await _performRequest(
      method: 'PUT',
      url: '$_sessionApiUrl/$itemType/$id',
      body: {
        'input': {'id': id, ...input},
      },
    );
  }

  Future<int> createDocument({
    required String filename,
    required Uint8List bytes,
    String? comment,
    String? name,
  }) async {
    final activeConfig = config.value;
    final currentSession = session.value;
    if (currentSession == null) {
      throw const GlpiApiException('No existe una sesion activa en GLPI.');
    }

    final uri = Uri.parse('$_sessionApiUrl/Document');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll({
      'App-Token': activeConfig.appToken,
      'Session-Token': currentSession.sessionToken,
    });
    request.fields['uploadManifest'] = jsonEncode({
      'input': {
        'name': name?.trim().isNotEmpty == true ? name!.trim() : filename,
        '_filename': [filename],
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    });
    request.files.add(
      http.MultipartFile.fromBytes('filename[0]', bytes, filename: filename),
    );

    return PerformanceMetrics.instance.measure('document.create', () async {
      try {
        final streamResponse = await _client
            .send(request)
            .timeout(const Duration(seconds: 40));
        final response = await http.Response.fromStream(streamResponse);
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return _extractMutationId(_decodeResponse(response.body));
        }
        throw GlpiApiException(
          _extractErrorMessage(response.body, response.statusCode),
          statusCode: response.statusCode,
        );
      } on TimeoutException {
        throw const GlpiApiException(
          'GLPI no respondio a tiempo al subir el documento.',
        );
      } on GlpiApiException {
        rethrow;
      } on Exception catch (error) {
        throw GlpiApiException('Error subiendo documento: $error');
      }
    }, endpoint: uri.toString());
  }

  Future<int> uploadDocument({
    required String itemType,
    required int itemId,
    required String filename,
    required Uint8List bytes,
  }) async {
    final documentId = await createDocument(filename: filename, bytes: bytes);
    await createItem('Document_Item', {
      'documents_id': documentId,
      'items_id': itemId,
      'itemtype': itemType,
    });
    return documentId;
  }

  Future<Uint8List> downloadDocumentBytes(int documentId) {
    return _downloadDocumentBytes(documentId, allowSessionRefresh: true);
  }

  Future<Uint8List> _downloadDocumentBytes(
    int documentId, {
    required bool allowSessionRefresh,
  }) async {
    final activeConfig = config.value;
    final currentSession = session.value;
    if (currentSession == null) {
      throw const GlpiApiException('No existe una sesion activa en GLPI.');
    }
    final uri = Uri.parse(
      '$_sessionApiUrl/Document/$documentId',
    ).replace(queryParameters: const {'alt': 'media'});
    return PerformanceMetrics.instance.measure('document.download', () async {
      try {
        final response = await _client
            .get(
              uri,
              headers: {
                'App-Token': activeConfig.appToken,
                'Session-Token': currentSession.sessionToken,
                'Accept': 'application/octet-stream',
              },
            )
            .timeout(const Duration(seconds: 40));
        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (response.bodyBytes.isEmpty) {
            throw const GlpiApiException(
              'GLPI devolvio un documento vacio.',
              statusCode: 502,
            );
          }
          return response.bodyBytes;
        }
        if (response.statusCode == 401 &&
            allowSessionRefresh &&
            currentSession.authMode == GlpiAuthMode.serviceToken &&
            activeConfig.userToken.trim().isNotEmpty) {
          await connectWithServiceToken(
            nextConfig: activeConfig,
            persistConfig: true,
          );
          return _downloadDocumentBytes(documentId, allowSessionRefresh: false);
        }
        if (response.statusCode == 401) {
          session.value = null;
          throw const GlpiApiException(
            'La sesion de GLPI expiro. Inicia sesion nuevamente.',
            statusCode: 401,
          );
        }
        throw GlpiApiException(
          _extractErrorMessage(response.body, response.statusCode),
          statusCode: response.statusCode,
        );
      } on TimeoutException {
        throw const GlpiApiException(
          'GLPI no respondio a tiempo al descargar el documento.',
        );
      } on GlpiApiException {
        rethrow;
      } on Exception catch (error) {
        throw GlpiApiException('Error descargando documento: $error');
      }
    }, endpoint: uri.toString());
  }

  Future<void> deleteItem(String itemType, int id) async {
    await _performRequest(
      method: 'DELETE',
      url: '$_sessionApiUrl/$itemType/$id',
      body: {
        'input': {'id': id},
      },
    );
  }

  Future<List<Map<String, dynamic>>> getAvailableEntities() async {
    final currentSession = session.value;
    List<Map<String, dynamic>> combined = [];

    // Función auxiliar para normalizar y agregar elementos únicos
    void addUnique(dynamic source) {
      if (source == null) return;
      List? list;
      if (source is List) {
        list = source;
      } else if (source is Map) {
        // GLPI puede devolver los datos en diferentes claves según la versión/configuración
        list =
            source['data'] ??
            source['value'] ??
            source['myentities'] ??
            source['entities'];
      }

      if (list != null) {
        for (var item in list) {
          if (item is Map) {
            final mapItem = Map<String, dynamic>.from(item);
            final id = (mapItem['id'] ?? mapItem['2'] ?? '').toString();
            if (id.isNotEmpty &&
                !combined.any((e) => e['id'].toString() == id)) {
              combined.add(mapItem);
            }
          }
        }
      }
    }

    // PASO 0: Sincronizar sesión actual (sin forzar Modo Maestro)
    // Simplemente verificamos que la sesión esté sana antes de buscar
    if (currentSession == null) return combined;

    // PASO 2: Prueba de múltiples endpoints y formatos
    final endpoints = [
      '/getMyEntities?is_recursive=true',
      '/Entity?is_recursive=true&expand_dropdowns=true',
      '/Entity?expand_dropdowns=true&is_recursive=1',
    ];

    for (var endpoint in endpoints) {
      try {
        final res = await _performRequest(
          method: 'GET',
          url: '$_sessionApiUrl$endpoint',
        );
        addUnique(res);
      } catch (_) {}
    }

    // PASO 3: Extracción desde los datos de sesión (Get Full Session)
    try {
      final raw = currentSession.raw;
      final sessionEntities = raw['glpiactiveentities'];
      if (sessionEntities != null) {
        addUnique(sessionEntities);
      }

      final profiles = raw['glpiprofiles'];
      if (profiles is Map) {
        for (var profile in profiles.values) {
          if (profile is Map) {
            // 1. Entidades directas del perfil
            if (profile['entities'] != null) {
              addUnique(profile['entities']);
            }
          }
        }
      }
    } catch (_) {}

    // PASO 3: Motor de búsqueda universal y Jerárquico
    try {
      // Intentamos buscar todas las entidades
      final searched = await searchItemsByCriteria(
        'Entity',
        fieldId: 1,
        value: '',
        searchType: 'contains',
      );
      for (var item in searched) {
        final id = (item['2'] ?? item['id'] ?? '').toString();
        final name = (item['1'] ?? item['name'] ?? item['completename'] ?? '')
            .toString();
        if (id.isNotEmpty && name.isNotEmpty) {
          if (!combined.any((e) => e['id'].toString() == id)) {
            combined.add({'id': id, 'name': name, 'completename': name});
          }
        }
      }
    } catch (_) {}

    // Si después de todo solo hay 1, intentamos una petición desesperada al diccionario de Entidades
    if (combined.length <= 1) {
      try {
        final rawEntityList = await _performRequest(
          method: 'GET',
          url: '$_sessionApiUrl/Entity/?is_recursive=1&range=0-100',
        );
        addUnique(rawEntityList);
      } catch (_) {}
    }

    return combined;
  }

  Future<void> switchEntity(int entityId) async {
    final currentSession = session.value;
    if (currentSession == null) {
      throw const GlpiApiException('No existe una sesion activa en GLPI.');
    }

    try {
      // Intento 1: POST Limpio (Con recursividad en false para AISLAR datos)
      await _performRequest(
        method: 'POST',
        url: '${currentSession.apiUrl}/changeActiveEntities',
        body: {
          'entities_id': entityId,
          'is_recursive':
              false, // Cambiado a false para no jalar datos de otros
        },
      );
    } catch (e) {
      // Intento 2: GET Fallback
      try {
        await _performRequest(
          method: 'GET',
          url:
              '${currentSession.apiUrl}/changeActiveEntities?entities_id=$entityId&is_recursive=0',
        );
      } catch (_) {
        rethrow;
      }
    }

    final entityPayload = await _performRequest(
      method: 'GET',
      url: '${currentSession.apiUrl}/getActiveEntities',
    );

    session.value = GlpiSession(
      apiUrl: currentSession.apiUrl,
      sessionToken: currentSession.sessionToken,
      userId: currentSession.userId,
      loginName: currentSession.loginName,
      displayName: currentSession.displayName,
      profileName: currentSession.profileName,
      profileId: currentSession.profileId,
      activeEntityName: _extractActiveEntityName(entityPayload),
      activeEntityId: _extractActiveEntityId(entityPayload),
      authMode: currentSession.authMode,
      isBootstrap: currentSession.isBootstrap,
      canManageAssets: currentSession.canManageAssets,
      canManageReceipts: currentSession.canManageReceipts,
      canManageUsers: currentSession.canManageUsers,
      raw: currentSession.raw,
    );

    await saveConfig(config.value.copyWith(entityId: entityId));
  }

  /// Consulta una ruta HTTP del mismo servidor GLPI usando la sesion activa.
  /// Esto permite usar plugins sin exponer servicios o llaves internas.
  Future<dynamic> getPluginJson(String pluginPath) {
    final normalizedPath = pluginPath.startsWith('/')
        ? pluginPath
        : '/$pluginPath';
    return _performRequest(
      method: 'GET',
      url: '$_glpiWebBaseUrl$normalizedPath',
    );
  }

  Future<dynamic> postPluginJson(
    String pluginPath, {
    Map<String, dynamic>? body,
  }) {
    final normalizedPath = pluginPath.startsWith('/')
        ? pluginPath
        : '/$pluginPath';
    return _performRequest(
      method: 'POST',
      url: '$_glpiWebBaseUrl$normalizedPath',
      body: body,
    );
  }

  Future<dynamic> _performRequest({
    required String method,
    required String url,
    Map<String, dynamic>? body,
    String? authorizationHeader,
    GlpiConfig? configOverride,
    bool allowWithoutSession = false,
    bool retryAfterServiceSessionRefresh = true,
  }) {
    final uri = Uri.parse(url);
    return PerformanceMetrics.instance.measure(
      _operationForRequest(method, uri),
      () => _performRequestUnmeasured(
        method: method,
        url: url,
        body: body,
        authorizationHeader: authorizationHeader,
        configOverride: configOverride,
        allowWithoutSession: allowWithoutSession,
        retryAfterServiceSessionRefresh: retryAfterServiceSessionRefresh,
      ),
      endpoint: url,
    );
  }

  Future<dynamic> _performRequestUnmeasured({
    required String method,
    required String url,
    Map<String, dynamic>? body,
    String? authorizationHeader,
    GlpiConfig? configOverride,
    bool allowWithoutSession = false,
    bool retryAfterServiceSessionRefresh = true,
  }) async {
    final activeConfig = configOverride ?? config.value;
    final currentSession = session.value;
    final uri = Uri.parse(url);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'App-Token': activeConfig.appToken,
    };

    if (authorizationHeader != null) {
      headers['Authorization'] = authorizationHeader;
    } else if (currentSession != null &&
        currentSession.sessionToken.isNotEmpty) {
      headers['Session-Token'] = currentSession.sessionToken;
    } else if (!allowWithoutSession) {
      throw const GlpiApiException('No existe una sesion activa en GLPI.');
    }

    final encodedBody = body == null ? null : jsonEncode(body);

    try {
      late final http.Response response;
      switch (method.toUpperCase()) {
        case 'GET':
          response = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 30));
          break;
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 30));
          break;
        case 'PUT':
          response = await _client
              .put(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 30));
          break;
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 30));
          break;
        default:
          throw GlpiApiException('Metodo HTTP no soportado: $method');
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (response.body.trim().isEmpty) {
          return <String, dynamic>{};
        }
        return _decodeResponse(response.body);
      }

      if (response.statusCode == 401 && allowWithoutSession == false) {
        if (currentSession?.authMode == GlpiAuthMode.serviceToken &&
            retryAfterServiceSessionRefresh &&
            activeConfig.userToken.trim().isNotEmpty) {
          await connectWithServiceToken(
            nextConfig: activeConfig,
            persistConfig: true,
          );
          return _performRequest(
            method: method,
            url: url,
            body: body,
            authorizationHeader: authorizationHeader,
            configOverride: configOverride,
            allowWithoutSession: allowWithoutSession,
            retryAfterServiceSessionRefresh: false,
          );
        }
        session.value = null;
        throw const GlpiApiException(
          'La sesion de GLPI expiro. Inicia sesion nuevamente.',
          statusCode: 401,
        );
      }

      if (kDebugMode) {
        debugPrint('GLPI $method ${uri.path}: HTTP ${response.statusCode}');
      }

      throw GlpiApiException(
        _extractErrorMessage(response.body, response.statusCode),
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      throw GlpiApiException('GLPI no respondio a tiempo en $url.');
    } on GlpiApiException {
      rethrow;
    } on Exception catch (error) {
      throw GlpiApiException(
        'No fue posible comunicar la app con GLPI en $url. $error',
      );
    }
  }

  String _operationForRequest(String method, Uri uri) {
    final path = uri.path.toLowerCase();
    final verb = method.toLowerCase();
    if (path.endsWith('/initsession')) return 'login';
    if (path.endsWith('/killsession')) return 'logout';
    if (path.contains('/search/user')) return 'users.search';
    if (path.contains('/user/')) return 'users.$verb';
    if (path.endsWith('/user')) return 'users.$verb';
    if (path.contains('/item_ticket')) return 'receipt.item_ticket.$verb';
    if (path.contains('/ticket_user')) return 'receipt.ticket_user.$verb';
    if (path.contains('/document_item')) {
      return 'receipt.document_item.$verb';
    }
    if (path.contains('/document')) return 'receipt.document.$verb';
    if (path.contains('/ticket')) return 'receipt.ticket.$verb';
    if (path.contains('/log')) return 'history.$verb';
    if (path.contains('/search/')) return 'search.$verb';
    const catalogPaths = <String>[
      '/location',
      '/entity',
      '/state',
      '/manufacturer',
      '/model',
      '/usertitle',
    ];
    if (catalogPaths.any(path.contains)) return 'catalog.$verb';
    const assetPaths = <String>[
      '/computer',
      '/monitor',
      '/printer',
      '/phone',
      '/peripheral',
      '/networkequipment',
    ];
    if (assetPaths.any(path.contains)) return 'inventory.$verb';
    return 'glpi.$verb';
  }

  dynamic _decodeResponse(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  String _extractErrorMessage(String body, int statusCode) {
    final decoded = _decodeResponse(body);
    if (decoded is Map<String, dynamic>) {
      final message = decoded['message']?.toString();
      if (message != null && message.isNotEmpty) {
        return 'GLPI respondio $statusCode: $message';
      }
      final error = decoded['error']?.toString();
      if (error != null && error.isNotEmpty) {
        return 'GLPI respondio $statusCode: $error';
      }
    }
    if (decoded is List && decoded.isNotEmpty) {
      return 'GLPI respondio $statusCode: ${decoded.first}';
    }
    return 'GLPI respondio con error $statusCode.';
  }

  Future<String> _discoverApiUrl(GlpiConfig workingConfig) async {
    final candidates = _buildApiCandidates(workingConfig.serverUrl);
    GlpiApiException? lastError;

    for (final candidate in candidates) {
      try {
        final response = await _performRequest(
          method: 'GET',
          url: '$candidate/initSession',
          configOverride: workingConfig,
          authorizationHeader: 'user_token ${workingConfig.userToken}',
          allowWithoutSession: true,
        );
        final token = _extractSessionToken(response);
        if (token.isNotEmpty) {
          return candidate;
        }
      } on GlpiApiException catch (error) {
        lastError = error;
        if ((error.statusCode == 401 || error.statusCode == 400) &&
            candidate.toLowerCase().contains('/apirest.php')) {
          break;
        }
      }
    }

    throw lastError ??
        const GlpiApiException('No se pudo detectar el endpoint de GLPI.');
  }

  List<String> _buildApiCandidates(String rawUrl) {
    var cleaned = rawUrl.trim().replaceAll(RegExp(r'\/+$'), '');
    if (cleaned.isEmpty) return const [];
    if (!cleaned.startsWith('http://') && !cleaned.startsWith('https://')) {
      final lower = cleaned.toLowerCase();
      final isLoopback =
          lower.startsWith('localhost') ||
          lower.startsWith('127.0.0.1') ||
          lower.startsWith('[::1]');
      cleaned = '${isLoopback ? 'http' : 'https'}://$cleaned';
    }

    final candidates = <String>[];

    void addCandidate(String value) {
      final normalized = value.replaceAll(RegExp(r'\/+$'), '');
      if (normalized.isNotEmpty && !candidates.contains(normalized)) {
        candidates.add(normalized);
      }
    }

    addCandidate(cleaned);

    final withoutApiRest = cleaned.replaceFirst(RegExp(r'/apirest\.php$'), '');
    final withoutApiV1 = cleaned.replaceFirst(RegExp(r'/api\.php/v1$'), '');
    final withoutApiV2 = cleaned.replaceFirst(RegExp(r'/api\.php/v2\.2$'), '');

    final bases = <String>{
      cleaned,
      withoutApiRest,
      withoutApiV1,
      withoutApiV2,
      withoutApiRest.replaceFirst(RegExp(r'/glpi$'), ''),
      withoutApiV1.replaceFirst(RegExp(r'/glpi$'), ''),
      withoutApiV2.replaceFirst(RegExp(r'/glpi$'), ''),
    };

    for (final base in bases.where((value) => value.isNotEmpty)) {
      addCandidate('$base/apirest.php');
      addCandidate('$base/glpi/apirest.php');
      addCandidate('$base/api.php/v1');
      addCandidate('$base/glpi/api.php/v1');
      addCandidate('$base/api.php/v2.2');
      addCandidate('$base/glpi/api.php/v2.2');
    }

    return candidates;
  }

  GlpiSession _buildSession({
    required String apiUrl,
    required dynamic sessionPayload,
    required GlpiAuthMode authMode,
  }) {
    final sessionData = sessionPayload is Map<String, dynamic>
        ? Map<String, dynamic>.from(
            (sessionPayload['session'] is Map)
                ? Map<String, dynamic>.from(sessionPayload['session'] as Map)
                : sessionPayload,
          )
        : <String, dynamic>{};

    final profileData = sessionData['glpiactiveprofile'] is Map
        ? Map<String, dynamic>.from(sessionData['glpiactiveprofile'] as Map)
        : <String, dynamic>{};

    final profileName = profileData['name']?.toString() ?? 'Usuario';
    final loginName =
        sessionData['glpiname']?.toString() ??
        config.value.lastLoginName ??
        config.value.alias;
    final displayName = _firstNonEmpty([
      sessionData['glpifriendlyname'],
      '${sessionData['glpifirstname'] ?? ''} ${sessionData['glpirealname'] ?? ''}'
          .trim(),
      loginName,
    ], fallback: loginName);

    final canManageAssets = _rightValue(profileData['computer']) > 1;
    final canManageReceipts = _rightValue(profileData['ticket']) > 1;
    final canManageUsers = _rightValue(profileData['user']) > 1;

    return GlpiSession(
      apiUrl: apiUrl,
      sessionToken: _extractSessionToken(sessionPayload),
      userId: _tryParseInt(sessionData['glpiID']),
      loginName: loginName,
      displayName: displayName,
      profileName: profileName,
      profileId: _tryParseInt(profileData['id']),
      activeEntityName: _extractActiveEntityName(sessionData),
      activeEntityId: _extractActiveEntityId(sessionData),
      authMode: authMode,
      isBootstrap: false,
      canManageAssets: canManageAssets,
      canManageReceipts: canManageReceipts,
      canManageUsers: canManageUsers,
      raw: sessionData,
    );
  }

  String _extractSessionToken(dynamic payload) {
    if (payload is Map<String, dynamic>) {
      return payload['session_token']?.toString() ?? '';
    }
    if (payload is Map) {
      return payload['session_token']?.toString() ?? '';
    }
    return '';
  }

  String _extractActiveEntityName(Map<String, dynamic> sessionData) {
    return _firstNonEmpty([
      sessionData['glpiactive_entity_name'],
      sessionData['active_entity_name'],
    ], fallback: 'Entidad activa');
  }

  int? _extractActiveEntityId(Map<String, dynamic> sessionData) {
    return _tryParseInt(
      sessionData['glpiactive_entity'] ?? sessionData['active_entity'],
    );
  }

  int _extractMutationId(dynamic payload) {
    if (payload is Map<String, dynamic>) {
      final id = _tryParseInt(payload['id']);
      if (id != null) return id;
    }
    if (payload is List && payload.isNotEmpty) {
      final first = payload.first;
      if (first is Map<String, dynamic>) {
        final id = _tryParseInt(first['id']);
        if (id != null) return id;
      }
    }
    throw const GlpiApiException('GLPI no devolvio el ID del registro creado.');
  }

  int _rightValue(Object? value) => _tryParseInt(value) ?? 0;

  String _firstNonEmpty(Iterable<Object?> values, {String fallback = ''}) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty && text.toLowerCase() != 'null') {
        return text;
      }
    }
    return fallback;
  }

  int? _tryParseInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  String get _sessionApiUrl {
    final currentSession = session.value;
    if (currentSession == null) {
      throw const GlpiApiException('No existe una sesion activa en GLPI.');
    }
    return currentSession.apiUrl;
  }

  String get _glpiWebBaseUrl {
    final apiUrl = _sessionApiUrl.replaceFirst(RegExp(r'/+$'), '');
    return apiUrl.replaceFirst(RegExp(r'/apirest\.php$'), '');
  }
}
