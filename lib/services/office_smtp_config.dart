class OfficeSmtpConfig {
  const OfficeSmtpConfig({
    this.host = 'smtp.gmail.com',
    this.port = 587,
    this.username = 'oscarhoradeaventura@gmail.com',
    this.password = 'ahvl uwzs lhit ulcd',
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
