import 'package:flutter_test/flutter_test.dart';
import 'package:inventoryfront/models/glpi_models.dart';
import 'package:inventoryfront/services/office_smtp_config.dart';

void main() {
  test('repository defaults do not embed GLPI or SMTP credentials', () {
    final glpi = GlpiConfig.defaults();
    const smtp = OfficeSmtpConfig();

    expect(glpi.appToken, isEmpty);
    expect(glpi.userToken, isEmpty);
    expect(smtp.username, isEmpty);
    expect(smtp.password, isEmpty);
  });

  test('GLPI URL without scheme defaults to HTTPS outside loopback', () {
    final publicConfig = GlpiConfig.fromJson({
      'serverUrl': 'glpi.example.test/apirest.php',
    });
    final localConfig = GlpiConfig.fromJson({
      'serverUrl': 'localhost:8081/apirest.php',
    });

    expect(publicConfig.serverUrl, startsWith('https://'));
    expect(localConfig.serverUrl, startsWith('http://'));
  });
}
