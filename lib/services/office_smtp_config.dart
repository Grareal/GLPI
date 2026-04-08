class OfficeSmtpConfig {
  const OfficeSmtpConfig({
<<<<<<< HEAD
    this.host = 'smtp.gmail.com',
=======
    this.host = 'smtp-mail.outlook.com',
>>>>>>> origin/main
    this.port = 587,
    this.username = 'tu_correo@gmail.com',
    this.password = 'tu_app_password_de_google',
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
      username != 'tu_correo@gmail.com' &&
      password != 'tu_app_password_de_google';
}
