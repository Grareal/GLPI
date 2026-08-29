import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/glpi_asset.dart';
import 'glpi_config.dart';
import '../models/user.dart';

class GlpiService {
  GlpiConfigData? _config;
  http.Client? _client;

  GlpiService();

  Future<bool> init() async {
    _config = await GlpiConfig.loadConfig();
    _client = http.Client();
    return _config != null;
  }

  String get _baseUrl => _config?.baseUrl ?? '';
  String get _authHeader => _config?.authHeader ?? '';

  Future<List<GlpiAsset>> getAssets({int range = 0}) async {
    if (_config == null && !await init()) {
      throw StateError('Configura GLPI antes de usar el servicio legado.');
    }
    final url = Uri.parse('$_baseUrl/Asset?range=$range');
    final response = await _client!.get(
      url,
      headers: {
        'Authorization': _authHeader,
        'App-Token': _config!.appToken,
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List<dynamic> assets = data['resources'] ?? [];
      return assets.map((a) => GlpiAsset.fromJson(a)).toList();
    }
    throw Exception('Error ${response.statusCode}: ${response.body}');
  }

  Future<GlpiAsset?> createAsset(GlpiAsset asset) async {
    if (_config == null && !await init()) {
      throw StateError('Configura GLPI antes de usar el servicio legado.');
    }
    final url = Uri.parse('$_baseUrl/Asset');
    final response = await _client!.post(
      url,
      headers: {
        'Authorization': _authHeader,
        'App-Token': _config!.appToken,
        'Content-Type': 'application/json',
      },
      body: json.encode(asset.toJson()),
    );

    if (response.statusCode == 201) {
      final data = json.decode(response.body);
      return GlpiAsset.fromJson(data);
    }
    throw Exception('Error ${response.statusCode}: ${response.body}');
  }

  Future<bool> updateAsset(int id, GlpiAsset asset) async {
    if (_config == null && !await init()) {
      throw StateError('Configura GLPI antes de usar el servicio legado.');
    }
    final url = Uri.parse('$_baseUrl/Asset/$id');
    final response = await _client!.put(
      url,
      headers: {
        'Authorization': _authHeader,
        'App-Token': _config!.appToken,
        'Content-Type': 'application/json',
      },
      body: json.encode(asset.toJson()),
    );
    return response.statusCode == 200;
  }

  Future<bool> deleteAsset(int id) async {
    if (_config == null && !await init()) {
      throw StateError('Configura GLPI antes de usar el servicio legado.');
    }
    final url = Uri.parse('$_baseUrl/Asset/$id');
    final response = await _client!.delete(
      url,
      headers: {'Authorization': _authHeader, 'App-Token': _config!.appToken},
    );
    return response.statusCode == 200;
  }

  Future<User?> getUser(String loginName) async {
    if (_config == null && !await init()) {
      throw StateError('Configura GLPI antes de usar el servicio legado.');
    }
    final url = Uri.parse('$_baseUrl/User?searchtext=$loginName');
    final response = await _client!.get(
      url,
      headers: {
        'Authorization': _authHeader,
        'App-Token': _config!.appToken,
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List<dynamic> users = data['resources'] ?? [];
      if (users.isNotEmpty) {
        final userData = users.first;
        return User(
          id: userData['id'].toString(),
          username: userData['name'] ?? '',
          email: userData['usertitles_id']?.toString() ?? '',
          role: userData['profiles_id']?.toString() ?? 'user',
          lastLogin: DateTime.now(),
        );
      }
    }
    return null;
  }

  Future<void> dispose() {
    _client?.close();
    return Future.value();
  }
}
