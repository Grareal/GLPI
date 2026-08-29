import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/legacy_models.dart';
import 'app_secret_store.dart';

class LegacyApiException implements Exception {
  final String message;
  final int? statusCode;
  const LegacyApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class LegacyApiService {
  LegacyApiService._();
  static final LegacyApiService instance = LegacyApiService._();

  static const String _configKey = 'legacy_api_config';
  static const String defaultBaseUrl = 'http://localhost:5192';
  static const String defaultApiKey = String.fromEnvironment('LEGACY_API_KEY');
  static const String _headerName = 'X-API-Key';
  static const String _apiKeySecretKey = 'legacy.api_key';

  final ValueNotifier<LegacyApiConfig> config = ValueNotifier(
    LegacyApiConfig.defaults(),
  );
  final http.Client _client = http.Client();

  Future<void> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_configKey);
    if (stored != null && stored.isNotEmpty) {
      try {
        final decoded = jsonDecode(stored);
        if (decoded is Map<String, dynamic>) {
          final legacy = LegacyApiConfig.fromJson(decoded);
          final apiKey = await AppSecretStore.readWithMigration(
            secureKey: _apiKeySecretKey,
            legacyValue: legacy.apiKey,
            fallback: defaultApiKey,
            deleteLegacy: () async {
              decoded.remove('apiKey');
            },
          );
          config.value = legacy.copyWith(apiKey: apiKey);
          await prefs.setString(
            _configKey,
            jsonEncode(config.value.toNonSensitiveJson()),
          );
        }
      } catch (_) {}
    } else {
      final apiKey = await AppSecretStore.instance.read(_apiKeySecretKey);
      if (apiKey != null && apiKey.isNotEmpty) {
        config.value = config.value.copyWith(apiKey: apiKey);
      }
    }
  }

  Future<void> saveConfig(LegacyApiConfig newConfig) async {
    config.value = newConfig;
    await AppSecretStore.instance.write(_apiKeySecretKey, newConfig.apiKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _configKey,
      jsonEncode(newConfig.toNonSensitiveJson()),
    );
  }

  String get _baseUrl => config.value.baseUrl;
  String get _apiKey => config.value.apiKey;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    _headerName: _apiKey,
  };

  Future<dynamic> _get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    try {
      final response = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      }
      throw LegacyApiException(
        'Error ${response.statusCode}: ${response.body}',
        statusCode: response.statusCode,
      );
    } on LegacyApiException {
      rethrow;
    } on Exception catch (e) {
      throw LegacyApiException('Error de conexion: $e');
    }
  }

  List<dynamic> _extractList(dynamic json) {
    if (json is List) return json;
    if (json is Map) {
      final data = json['data'];
      if (data is Map && data['items'] is List) return data['items'];
      final v = json['value'] ?? json['data'] ?? json['items'];
      if (v is List) return v;
    }
    return [];
  }

  Map<String, dynamic>? _extractItem(dynamic json) {
    if (json is Map<String, dynamic>) {
      if (json.containsKey('value') || json.containsKey('data')) {
        final inner = json['value'] ?? json['data'];
        if (inner is Map<String, dynamic>) return inner;
      }
      return json;
    }
    return null;
  }

  Future<List<T>> _mapList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson, {
    Map<String, String>? query,
  }) async {
    final json = await _get(path, query: query);
    final list = _extractList(json);
    return list.whereType<Map<String, dynamic>>().map(fromJson).toList();
  }

  Future<T?> _mapSingle<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final json = await _get(path);
    final item = _extractItem(json);
    if (item != null) return fromJson(item);
    return null;
  }

  Future<List<LegacyEmpresa>> getEmpresas() async {
    final json = await _get('/api/v1/inventory/empresas');
    final list = _extractList(json);
    return list.map((e) => LegacyEmpresa.fromJson(e)).toList();
  }

  Future<List<LegacyArticulo>> getArticulos({
    int page = 1,
    int pageSize = 50,
    String? descripcion,
    String? noSerie,
    String? noInterno,
    int? idEstatus,
    int? idFamilia,
  }) async {
    final params = <String, String>{'Page': '$page', 'PageSize': '$pageSize'};
    if (descripcion != null && descripcion.isNotEmpty)
      params['descripcion'] = descripcion;
    if (noSerie != null && noSerie.isNotEmpty) params['noSerie'] = noSerie;
    if (noInterno != null && noInterno.isNotEmpty)
      params['noInterno'] = noInterno;
    if (idEstatus != null) params['idEstatus'] = '$idEstatus';
    if (idFamilia != null) params['idFamilia'] = '$idFamilia';
    final json = await _get('/api/v1/inventory/articulos', query: params);
    final items = _extractList(json);
    return items.map((e) => LegacyArticulo.fromJson({'data': e})).toList();
  }

  Future<LegacyArticulo?> getArticuloById(int id) =>
      _mapSingle('/api/v1/inventory/articulos/$id', LegacyArticulo.fromJson);

  Future<LegacyArticulo?> getArticuloBySerie(String noSerie) => _mapSingle(
    '/api/v1/inventory/articulos/serie/$noSerie',
    LegacyArticulo.fromJson,
  );

  Future<List<LegacyCatalogoItem>> getMarcas() =>
      _mapList('/api/v1/inventory/marcas', LegacyCatalogoItem.fromJson);

  Future<List<LegacyCatalogoItem>> getFamilias() =>
      _mapList('/api/v1/inventory/familias', LegacyCatalogoItem.fromJson);

  Future<List<LegacyCatalogoItem>> getProveedores() =>
      _mapList('/api/v1/inventory/proveedores', LegacyCatalogoItem.fromJson);

  Future<List<LegacyCatalogoItem>> getUbicaciones() =>
      _mapList('/api/v1/inventory/ubicaciones', LegacyCatalogoItem.fromJson);

  Future<List<LegacyResguardo>> getResguardos({
    int page = 1,
    int pageSize = 50,
    String? folio,
    String? empresa,
    String? empleado,
  }) async {
    final params = <String, String>{'Page': '$page', 'PageSize': '$pageSize'};
    if (folio != null && folio.isNotEmpty) params['folio'] = folio;
    if (empresa != null && empresa.isNotEmpty) params['empresa'] = empresa;
    if (empleado != null && empleado.isNotEmpty)
      params['claveEmpleado'] = empleado;
    final json = await _get('/api/v1/resguardos', query: params);
    final items = _extractList(json);
    return items.map((e) => LegacyResguardo.fromJson({'data': e})).toList();
  }

  Future<LegacyResguardo?> getResguardoByFolio(String folio) async {
    try {
      return await _mapSingle(
        '/api/v1/resguardos/$folio',
        LegacyResguardo.fromJson,
      );
    } on LegacyApiException {
      return null;
    }
  }

  Future<List<LegacyResguardoDetalle>> getResguardoDetalle(String folio) async {
    final json = await _get('/api/v1/resguardos/$folio/detalle');
    final items = _extractList(json);
    return items.map((e) => LegacyResguardoDetalle.fromJson(e)).toList();
  }

  Future<LegacyEmpleado?> getEmpleado(String empresa, String empleado) async {
    try {
      return await _mapSingle(
        '/api/v1/empleados/$empresa/$empleado',
        LegacyEmpleado.fromJson,
      );
    } on LegacyApiException {
      return null;
    }
  }

  Future<List<LegacyFactura>> getFacturas({String? noFactura}) {
    final params = <String, String>{'Page': '1', 'PageSize': '100'};
    if (noFactura != null && noFactura.isNotEmpty)
      params['noFactura'] = noFactura;
    return _mapList('/api/v1/facturas', LegacyFactura.fromJson, query: params);
  }

  Future<LegacyFactura?> getFacturaByNoFactura(String noFactura) async {
    try {
      return await _mapSingle(
        '/api/v1/facturas/$noFactura',
        LegacyFactura.fromJson,
      );
    } on LegacyApiException {
      return null;
    }
  }

  void dispose() => _client.close();
}

class LegacyApiConfig {
  final String baseUrl;
  final String apiKey;

  const LegacyApiConfig({required this.baseUrl, required this.apiKey});

  factory LegacyApiConfig.defaults() => const LegacyApiConfig(
    baseUrl: LegacyApiService.defaultBaseUrl,
    apiKey: LegacyApiService.defaultApiKey,
  );

  factory LegacyApiConfig.fromJson(Map<String, dynamic> json) =>
      LegacyApiConfig(
        baseUrl: json['baseUrl']?.toString() ?? LegacyApiService.defaultBaseUrl,
        apiKey: json['apiKey']?.toString() ?? LegacyApiService.defaultApiKey,
      );

  Map<String, dynamic> toJson() => {'baseUrl': baseUrl, 'apiKey': apiKey};

  Map<String, dynamic> toNonSensitiveJson() => {'baseUrl': baseUrl};

  LegacyApiConfig copyWith({String? baseUrl, String? apiKey}) =>
      LegacyApiConfig(
        baseUrl: baseUrl ?? this.baseUrl,
        apiKey: apiKey ?? this.apiKey,
      );
}
