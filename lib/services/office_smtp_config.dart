class OfficeSmtpConfig {
  const OfficeSmtpConfig({
    this.host = 'smtp-mail.outlook.com',
    this.port = 587,
    this.username = 'correos.resguardos@outlook.com',
    this.password = 'Pr3st4m0T1.2025',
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
}
