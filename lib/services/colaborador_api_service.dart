import '../models/legacy_models.dart';
import 'glpi_api_service.dart';

class ColaboradorApiException implements Exception {
  const ColaboradorApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ColaboradorGlpiUser {
  const ColaboradorGlpiUser({
    required this.id,
    required this.login,
    required this.displayName,
    required this.created,
  });

  factory ColaboradorGlpiUser.fromJson(Map<String, dynamic> json) {
    return ColaboradorGlpiUser(
      id: int.tryParse(json['glpiUserId']?.toString() ?? '') ?? 0,
      login: json['login']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      created: json['created'] == true,
    );
  }

  final int id;
  final String login;
  final String displayName;
  final bool created;
}

/// Cliente del plugin de colaboradores instalado en GLPI.
/// Flutter nunca conoce la URL ni la llave de ApiColaborador.
class ColaboradorApiService {
  ColaboradorApiService._();

  static final ColaboradorApiService instance = ColaboradorApiService._();

  Future<List<LegacyEmpresa>> getEmpresas() async {
    final json = await _get('/plugins/colaboradores/api/empresas');
    if (json is! List) return const [];
    return json
        .whereType<Map>()
        .map((item) => LegacyEmpresa.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<LegacyEmpleado?> getEmpleado(String empresa, String empleado) async {
    try {
      final json = await _get(
        '/plugins/colaboradores/api/colaboradores/${Uri.encodeComponent(empresa)}/${Uri.encodeComponent(empleado)}',
      );
      return json is Map
          ? LegacyEmpleado.fromJson(Map<String, dynamic>.from(json))
          : null;
    } on ColaboradorApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<ColaboradorGlpiUser> ensureGlpiUser(
    String empresa,
    String empleado,
  ) async {
    try {
      final json = await GlpiApiService.instance.postPluginJson(
        '/plugins/colaboradores/api/colaboradores/${Uri.encodeComponent(empresa)}/${Uri.encodeComponent(empleado)}/ensure-user',
      );
      if (json is Map) {
        final result = ColaboradorGlpiUser.fromJson(
          Map<String, dynamic>.from(json),
        );
        if (result.id > 0) return result;
      }
      throw const ColaboradorApiException(
        'GLPI no devolvio el usuario de catalogo creado.',
      );
    } on GlpiApiException catch (error) {
      throw ColaboradorApiException(
        error.message,
        statusCode: error.statusCode,
      );
    }
  }

  Future<dynamic> _get(String path) async {
    try {
      return await GlpiApiService.instance.getPluginJson(path);
    } on GlpiApiException catch (error) {
      throw ColaboradorApiException(
        error.message,
        statusCode: error.statusCode,
      );
    } on ColaboradorApiException {
      rethrow;
    } on Object {
      throw const ColaboradorApiException(
        'GLPI no pudo consultar el servicio de colaboradores.',
      );
    }
  }
}
