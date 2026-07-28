import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/glpi_models.dart';

class GlpiApiException implements Exception {
  const GlpiApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class GlpiApiService {
  GlpiApiService._();

  static final GlpiApiService instance = GlpiApiService._();

  static const String _configKey = 'glpi_config';
  static const String bootstrapLogin = 'pipe';
  static const String bootstrapPassword = 'pipelong';

  final http.Client _client = http.Client();
  final ValueNotifier<GlpiConfig> config = ValueNotifier(GlpiConfig.defaults());
  final ValueNotifier<GlpiSession?> session = ValueNotifier(null);

  Future<void> loadConfig() async {
    final preferences = await SharedPreferences.getInstance();
    final storedJson = preferences.getString(_configKey);
    if (storedJson == null || storedJson.isEmpty) {
      return;
    }

    final decoded = jsonDecode(storedJson);
    if (decoded is Map<String, dynamic>) {
      config.value = GlpiConfig.fromJson(decoded);
    } else if (decoded is Map) {
      config.value = GlpiConfig.fromJson(Map<String, dynamic>.from(decoded));
    }

    final migratedConfig = config.value;
    if (storedJson != jsonEncode(migratedConfig.toJson())) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        _configKey,
        jsonEncode(migratedConfig.toJson()),
      );
    }
  }

  Future<void> saveConfig(GlpiConfig newConfig) async {
    config.value = newConfig;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_configKey, jsonEncode(newConfig.toJson()));
  }

  Future<GlpiSession> connectWithServiceToken({
    GlpiConfig? nextConfig,
    bool persistConfig = true,
    String? actingLogin,
    String? actingDisplayName,
    String? forcedProfileName,
    bool forceSuperAdmin = false,
    GlpiAuthMode authMode = GlpiAuthMode.serviceToken,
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
      authMode: authMode,
      actingLogin: actingLogin,
      actingDisplayName: actingDisplayName,
      forcedProfileName: forcedProfileName,
      forceSuperAdmin: forceSuperAdmin,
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
          if (error.statusCode == 401 || error.statusCode == 400) {
            // Un 401 o 400 significa que el endpoint es correcto pero la autenticación u options son inválidos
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

  Future<GlpiSession> connectAsBootstrapAdmin({String? serverUrl}) async {
    final workingConfig = config.value.copyWith(
      serverUrl: serverUrl?.trim().isNotEmpty == true
          ? serverUrl!.trim()
          : config.value.serverUrl,
    );
    final bootstrapUserId = await ensureBootstrapUserExists(
      configOverride: workingConfig,
    );

    return connectWithServiceToken(
      nextConfig: workingConfig,
      actingLogin: bootstrapLogin,
      actingDisplayName: 'Pipe Long',
      forcedProfileName: 'Super-Admin',
      forceSuperAdmin: true,
      authMode: GlpiAuthMode.bootstrap,
      persistConfig: true,
    ).then((builtSession) {
      final enriched = GlpiSession(
        apiUrl: builtSession.apiUrl,
        sessionToken: builtSession.sessionToken,
        userId: bootstrapUserId,
        loginName: bootstrapLogin,
        displayName: 'Pipe Long',
        profileName: 'Super-Admin',
        profileId: 4,
        activeEntityName: builtSession.activeEntityName,
        activeEntityId: builtSession.activeEntityId,
        authMode: GlpiAuthMode.bootstrap,
        isBootstrap: true,
        canManageAssets: true,
        canManageReceipts: true,
        canManageUsers: true,
        raw: builtSession.raw,
      );
      session.value = enriched;
      return enriched;
    });
  }

  Future<int> ensureBootstrapUserExists({GlpiConfig? configOverride}) async {
    final workingConfig = configOverride ?? config.value;
    final previousSession = session.value;
    await connectWithServiceToken(
      nextConfig: workingConfig,
      persistConfig: false,
    );

    try {
      final users = await listItems('User', start: 0, end: 500);
      final existing = users.firstWhere(
        (user) => user['name']?.toString().toLowerCase() == bootstrapLogin,
        orElse: () => <String, dynamic>{},
      );
      if (existing.isNotEmpty) {
        return int.tryParse(existing['id'].toString()) ?? 0;
      }

      final createdId = await createItem('User', {
        'name': bootstrapLogin,
        'firstname': 'Pipe',
        'realname': 'Long',
        'password': bootstrapPassword,
        'password2': bootstrapPassword,
        'email': 'pipe@local.invalid',
        'comment': 'Super admin bootstrap para la app de activos',
        'is_active': 1,
      });
      return createdId;
    } finally {
      session.value = previousSession;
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
  }) async {
    final response = await _performRequest(
      method: 'GET',
      url:
          '$_sessionApiUrl/search/$itemType?criteria[0][field]=$fieldId&criteria[0][searchtype]=$searchType&criteria[0][value]=$value&expand_dropdowns=true',
    );

    // El endpoint de busqueda devuelve un objeto con 'data' (lista de resultados) y metadatos
    if (response is Map<String, dynamic> && response['data'] is List) {
      return (response['data'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> getItem(String itemType, int id) async {
    final response = await _performRequest(
      method: 'GET',
      url: '$_sessionApiUrl/$itemType/$id?expand_dropdowns=true',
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
  }) async {
    final response = await _performRequest(
      method: 'GET',
      url: '$_sessionApiUrl/$itemType/$id/$relation/?expand_dropdowns=true',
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

  Future<void> uploadDocument({
    required String itemType,
    required int itemId,
    required String filename,
    required Uint8List bytes,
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

    final uploadManifest = {
      'input': {
        'name': filename,
        '_filename': [filename],
      },
    };

    request.fields['uploadManifest'] = jsonEncode(uploadManifest);
    request.files.add(
      http.MultipartFile.fromBytes('uploadFile[]', bytes, filename: filename),
    );

    try {
      final streamResponse = await _client
          .send(request)
          .timeout(const Duration(seconds: 40));
      final response = await http.Response.fromStream(streamResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final int docId = _extractMutationId(data);

        await createItem('Document_Item', {
          'documents_id': docId,
          'items_id': itemId,
          'itemtype': itemType,
        });
      } else {
        throw GlpiApiException(
          'Subida fallida con codigo ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      if (e is GlpiApiException) rethrow;
      throw GlpiApiException('Error subiendo documento: $e');
    }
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

    // PASO 1: Búsqueda Directa por nombres conocidos (como oscar y pipe)
    // A veces la búsqueda general falla pero la específica no.
    final knownNames = ['oscar', 'pipe', 'vidanta'];
    for (var name in knownNames) {
      try {
        final res = await searchItemsByCriteria(
          'Entity',
          fieldId: 1,
          value: name,
          searchType: 'contains',
        );
        for (var item in res) {
          if (item is Map) {
            final id = (item['2'] ?? item['id'] ?? '').toString();
            final n = (item['1'] ?? item['name'] ?? item['completename'] ?? '')
                .toString();
            if (id.isNotEmpty && n.isNotEmpty) {
              if (!combined.any((e) => e['id'].toString() == id)) {
                combined.add({'id': id, 'name': n, 'completename': n});
              }
            }
          }
        }
      } catch (_) {}
    }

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
    if (currentSession != null && currentSession.raw != null) {
      try {
        final raw = currentSession.raw!;
        final sessionEntities = raw['session']?['glpiactiveentities'];
        if (sessionEntities != null) {
          addUnique(sessionEntities);
        }

        final profiles = raw['session']?['glpiprofiles'];
        if (profiles is Map) {
          for (var profile in profiles.values) {
            if (profile is Map) {
              // 1. Entidades directas del perfil
              if (profile['entities'] != null) {
                addUnique(profile['entities']);
              }
              // 2. Intentar buscar entidades por nombres comunes si el perfil sugiere acceso
              final profileName =
                  profile['name']?.toString().toLowerCase() ?? '';
              if (profileName.contains('admin') ||
                  profileName.contains('super')) {
                // Si es admin, intentamos buscar 'oscar' explícitamente en este contexto
                knownNames.add('oscar');
              }
            }
          }
        }
      } catch (_) {}
    }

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
        if (item is Map) {
          final id = (item['2'] ?? item['id'] ?? '').toString();
          final name = (item['1'] ?? item['name'] ?? item['completename'] ?? '')
              .toString();
          if (id.isNotEmpty && name.isNotEmpty) {
            if (!combined.any((e) => e['id'].toString() == id)) {
              combined.add({'id': id, 'name': name, 'completename': name});
            }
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

  Future<dynamic> _performRequest({
    required String method,
    required String url,
    Map<String, dynamic>? body,
    String? authorizationHeader,
    GlpiConfig? configOverride,
    bool allowWithoutSession = false,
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
    } else if (currentSession != null && currentSession.sessionToken.isNotEmpty) {
      headers['Session-Token'] = currentSession.sessionToken;
    } else if (!allowWithoutSession) {
      // Intentar reconectar automáticamente
      if (config.value.userToken.isNotEmpty) {
        try {
          await connectWithServiceToken(persistConfig: true);
          final newSession = session.value;
          if (newSession != null && newSession.sessionToken.isNotEmpty) {
            headers['Session-Token'] = newSession.sessionToken;
          }
        } catch (_) {
          throw const GlpiApiException('No existe una sesion activa en GLPI.');
        }
      } else {
        throw const GlpiApiException('No existe una sesion activa en GLPI.');
      }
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

      // Sesión expirada — intentar reconectar
      if (response.statusCode == 401 && allowWithoutSession == false) {
        print('--- SESION EXPIRADA, intentando reconectar ---');
        try {
          final stored = config.value;
          if (stored.userToken.isNotEmpty) {
            await connectWithServiceToken(nextConfig: stored, persistConfig: true);
          }
        } catch (_) {}
      }

      // Log detallado para desarrollo/soporte
      print('--- ERROR API GLPI ---');
      print('URL: $url');
      print('Status: ${response.statusCode}');
      print('Body: ${response.body}');
      print('----------------------');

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
        if (error.statusCode == 401 || error.statusCode == 400) {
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
      cleaned = 'http://$cleaned';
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
      addCandidate('$base/api.php/v2.2');
      addCandidate('$base/glpi/api.php/v2.2');
      addCandidate('$base/apirest.php');
      addCandidate('$base/glpi/apirest.php');
      addCandidate('$base/api.php/v1');
      addCandidate('$base/glpi/api.php/v1');
    }

    return candidates;
  }

  GlpiSession _buildSession({
    required String apiUrl,
    required dynamic sessionPayload,
    required GlpiAuthMode authMode,
    String? actingLogin,
    String? actingDisplayName,
    String? forcedProfileName,
    bool forceSuperAdmin = false,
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

    final profileName =
        forcedProfileName ?? profileData['name']?.toString() ?? 'Usuario';
    final loginName =
        actingLogin ??
        sessionData['glpiname']?.toString() ??
        config.value.lastLoginName ??
        config.value.alias;
    final displayName =
        actingDisplayName ??
        _firstNonEmpty([
          sessionData['glpifriendlyname'],
          '${sessionData['glpifirstname'] ?? ''} ${sessionData['glpirealname'] ?? ''}'
              .trim(),
          loginName,
        ], fallback: loginName);

    final canManageAssets =
        forceSuperAdmin || _rightValue(profileData['computer']) > 1;
    final canManageReceipts =
        forceSuperAdmin || _rightValue(profileData['ticket']) > 1;
    final canManageUsers = forceSuperAdmin;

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
      isBootstrap: forceSuperAdmin || authMode == GlpiAuthMode.bootstrap,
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
}
