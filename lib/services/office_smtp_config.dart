import 'package:shared_preferences/shared_preferences.dart';

import 'app_secret_store.dart';

class OfficeSmtpConfig {
  const OfficeSmtpConfig({
    this.host = 'smtp.gmail.com',
    this.port = 587,
    this.username = '',
    this.password = '',
    this.senderName = 'Resguardos TI',
    this.ignoreBadCertificate = false,
    this.useStartTls = true,
  });

  final String host;
  final int port;
  final String username;
  final String password;
  final String senderName;
  final bool ignoreBadCertificate;
  final bool useStartTls;

  bool get isConfigured =>
      username.trim().isNotEmpty &&
      password.trim().isNotEmpty &&
      username != 'tu_correo@outlook.com' &&
      password != 'tu_password';

  static const String _hostKey = 'smtp_host';
  static const String _portKey = 'smtp_port';
  static const String _usernameKey = 'smtp_username';
  static const String _passwordKey = 'smtp_password';
  static const String _passwordSecretKey = 'smtp.password';
  static const String _senderNameKey = 'smtp_sender_name';
  static const String _startTlsKey = 'smtp_start_tls';
  static const String _ignoreBadCertKey = 'smtp_ignore_bad_cert';

  static Future<OfficeSmtpConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    const defaults = OfficeSmtpConfig();
    final password = await AppSecretStore.readWithMigration(
      secureKey: _passwordSecretKey,
      legacyValue: prefs.getString(_passwordKey) ?? '',
      fallback: defaults.password,
      deleteLegacy: () => prefs.remove(_passwordKey),
    );
    return OfficeSmtpConfig(
      host: prefs.getString(_hostKey) ?? defaults.host,
      port: prefs.getInt(_portKey) ?? defaults.port,
      username: prefs.getString(_usernameKey) ?? defaults.username,
      password: password,
      senderName: prefs.getString(_senderNameKey) ?? defaults.senderName,
      useStartTls: prefs.getBool(_startTlsKey) ?? defaults.useStartTls,
      ignoreBadCertificate:
          prefs.getBool(_ignoreBadCertKey) ?? defaults.ignoreBadCertificate,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_hostKey, host.trim());
    await prefs.setInt(_portKey, port);
    await prefs.setString(_usernameKey, username.trim());
    await AppSecretStore.instance.write(_passwordSecretKey, password);
    await prefs.remove(_passwordKey);
    await prefs.setString(_senderNameKey, senderName.trim());
    await prefs.setBool(_startTlsKey, useStartTls);
    await prefs.setBool(_ignoreBadCertKey, ignoreBadCertificate);
  }

  OfficeSmtpConfig copyWith({
    String? host,
    int? port,
    String? username,
    String? password,
    String? senderName,
    bool? ignoreBadCertificate,
    bool? useStartTls,
  }) {
    return OfficeSmtpConfig(
      host: host ?? this.host,
      port: port ?? this.port,
      username: username ?? this.username,
      password: password ?? this.password,
      senderName: senderName ?? this.senderName,
      ignoreBadCertificate: ignoreBadCertificate ?? this.ignoreBadCertificate,
      useStartTls: useStartTls ?? this.useStartTls,
    );
  }
}
