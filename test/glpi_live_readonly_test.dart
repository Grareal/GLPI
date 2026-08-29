import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/models/glpi_models.dart';
import 'package:inventoryfront/services/app_secret_store.dart';
import 'package:inventoryfront/services/glpi_api_service.dart';
import 'package:inventoryfront/services/glpi_users_repository.dart';
import 'package:inventoryfront/services/last_login_service.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class _MemorySecretStore implements SecretStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

void main() {
  // These clients must be eagerly created before TestWidgetsFlutterBinding
  // installs its deterministic HTTP override (which returns 400 otherwise).
  final liveHttpClient = http.Client();
  final liveApiService = GlpiApiService.instance;
  TestWidgetsFlutterBinding.ensureInitialized();

  final environment = Platform.environment;
  final enabled = environment['GLPI_E2E_RUN'] == '1';

  test(
    'GLPI Legacy API current Flutter implementation is read-only compatible',
    () async {
      final endpoint = environment['GLPI_E2E_ENDPOINT']?.trim() ?? '';
      final username = environment['GLPI_E2E_USERNAME']?.trim() ?? '';
      final password = environment['GLPI_E2E_PASSWORD'] ?? '';
      final appToken = environment['GLPI_E2E_APP_TOKEN'] ?? '';
      final reportPath = environment['GLPI_E2E_FLUTTER_REPORT']?.trim() ?? '';

      expect(endpoint, isNotEmpty, reason: 'Missing GLPI_E2E_ENDPOINT');
      expect(username, isNotEmpty, reason: 'Missing GLPI_E2E_USERNAME');
      expect(password, isNotEmpty, reason: 'Missing GLPI_E2E_PASSWORD');
      expect(appToken, isNotEmpty, reason: 'Missing GLPI_E2E_APP_TOKEN');

      SharedPreferences.setMockInitialValues(<String, Object>{});
      AppSecretStore.instance = _MemorySecretStore();

      final api = liveApiService;
      api.config.value = GlpiConfig.defaults().copyWith(
        serverUrl: endpoint,
        appToken: appToken,
        userToken: '',
        lastLoginName: username,
      );

      final timings = <String, int>{};
      final evidence = <String, Object?>{};
      Object? liveFailure;
      StackTrace? liveStackTrace;

      Future<T> timed<T>(String name, Future<T> Function() action) async {
        final stopwatch = Stopwatch()..start();
        try {
          return await action();
        } finally {
          stopwatch.stop();
          timings[name] = stopwatch.elapsedMilliseconds;
        }
      }

      try {
        final directStopwatch = Stopwatch()..start();
        final authorization = base64Encode(utf8.encode('$username:$password'));
        final directResponse = await liveHttpClient
            .get(
              Uri.parse('$endpoint/initSession?get_full_session=true'),
              headers: <String, String>{
                'Accept': 'application/json',
                'Content-Type': 'application/json',
                'Authorization': 'Basic $authorization',
                'App-Token': appToken,
              },
            )
            .timeout(const Duration(seconds: 30));
        directStopwatch.stop();
        timings['rawDartInitSession'] = directStopwatch.elapsedMilliseconds;
        evidence['rawDartInitStatus'] = directResponse.statusCode;
        final directJson = jsonDecode(directResponse.body);
        if (directResponse.statusCode == 200 && directJson is Map) {
          final directSessionToken =
              directJson['session_token']?.toString() ?? '';
          evidence['rawDartSessionTokenObtained'] =
              directSessionToken.isNotEmpty;
          if (directSessionToken.isNotEmpty) {
            final killResponse = await liveHttpClient.get(
              Uri.parse('$endpoint/killSession'),
              headers: <String, String>{
                'Accept': 'application/json',
                'Content-Type': 'application/json',
                'Session-Token': directSessionToken,
                'App-Token': appToken,
              },
            );
            evidence['rawDartKillStatus'] = killResponse.statusCode;
          }
        } else if (directJson is List && directJson.isNotEmpty) {
          evidence['rawDartErrorCode'] = directJson.first.toString();
        }

        final session = await timed(
          'initSessionWithFullSession',
          () => api.connectWithCredentials(
            serverUrl: endpoint,
            login: username,
            password: password,
          ),
        );

        final lastSuccessfulLogin = await const LastLoginService().read();
        expect(lastSuccessfulLogin, isNotNull);
        expect(
          DateTime.now().difference(lastSuccessfulLogin!).abs(),
          lessThan(const Duration(minutes: 1)),
        );
        evidence['lastLoginRecordedAtAuthentication'] = true;

        expect(session.sessionToken, isNotEmpty);
        expect(
          session.apiUrl,
          anyOf(endpoint, '${endpoint.replaceAll(RegExp(r'/+$'), '')}/'),
        );
        evidence.addAll(<String, Object?>{
          'authenticated': true,
          'apiUrl': session.apiUrl,
          'profileName': session.profileName,
          'profileId': session.profileId,
          'activeEntityName': session.activeEntityName,
          'activeEntityId': session.activeEntityId,
          'canManageAssets': session.canManageAssets,
          'canManageReceipts': session.canManageReceipts,
          'canManageUsers': session.canManageUsers,
        });

        final users = await timed(
          'listUsers',
          () => api.listItems('User', start: 0, end: 9),
        );
        evidence['usersReturned'] = users.length;
        final usersPage = await timed(
          'usersFirstPage',
          () => GlpiUsersRepository.instance.fetchPage(limit: 20),
        );
        evidence['usersFirstPageReturned'] = usersPage.items.length;
        evidence['usersTotalCount'] = usersPage.totalCount;

        const assetTypes = <String>[
          'Computer',
          'Monitor',
          'Printer',
          'Phone',
          'Peripheral',
        ];
        Map<String, dynamic>? firstAsset;
        String? firstAssetType;
        var assetsReturned = 0;
        for (final itemType in assetTypes) {
          final items = await timed(
            'list$itemType',
            () => api.listItems(itemType, start: 0, end: 9),
          );
          assetsReturned += items.length;
          if (firstAsset == null && items.isNotEmpty) {
            firstAsset = items.first;
            firstAssetType = itemType;
          }
        }
        evidence['assetsReturned'] = assetsReturned;

        if (firstAsset != null && firstAssetType != null) {
          final id = int.tryParse(firstAsset['id']?.toString() ?? '');
          if (id != null) {
            final detail = await timed(
              'assetDetail',
              () => api.getItem(firstAssetType!, id),
            );
            evidence['assetDetailValidated'] = detail.isNotEmpty;
            final query = detail['name']?.toString().trim() ?? '';
            if (query.isNotEmpty) {
              final results = await timed(
                'searchAsset',
                () => api.searchItemsByCriteria(
                  firstAssetType!,
                  fieldId: 1,
                  value: query,
                  start: 0,
                  end: 9,
                ),
              );
              evidence['assetSearchReturned'] = results.length;
            }
          }
        }

        for (final itemType in const <String>['Location', 'Entity', 'State']) {
          final values = await timed(
            'list$itemType',
            () => api.listItems(itemType, start: 0, end: 19),
          );
          evidence['${itemType.toLowerCase()}Returned'] = values.length;
        }

        final userSearch = await timed(
          'searchUser',
          () => api.searchItemsByCriteria(
            'User',
            fieldId: 1,
            value: username,
            start: 0,
            end: 9,
          ),
        );
        evidence['userSearchReturned'] = userSearch.length;
        final pagedUserSearch = await timed(
          'pagedUserSearch',
          () => GlpiUsersRepository.instance.fetchPage(
            query: username,
            limit: 20,
          ),
        );
        evidence['pagedUserSearchReturned'] = pagedUserSearch.items.length;
      } catch (error, stackTrace) {
        liveFailure = error;
        liveStackTrace = stackTrace;
        evidence['error'] = error.toString();
      } finally {
        await timed('killSession', api.disconnect);
        evidence['sessionClosed'] = api.session.value == null;
      }

      final report = <String, Object?>{
        'source': 'flutter-current-implementation',
        'generatedAt': DateTime.now().toUtc().toIso8601String(),
        'evidence': evidence,
        'timingsMs': timings,
      };
      if (reportPath.isNotEmpty) {
        await File(
          reportPath,
        ).writeAsString(const JsonEncoder.withIndent('  ').convert(report));
      }
      // Deliberately prints only the allow-listed report. No credentials or
      // session token are present in this object.
      // ignore: avoid_print
      print(jsonEncode(report));
      if (liveFailure != null) {
        Error.throwWithStackTrace(
          liveFailure,
          liveStackTrace ?? StackTrace.current,
        );
      }
    },
    skip: enabled ? false : 'Set GLPI_E2E_RUN=1 for the local read-only test.',
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
