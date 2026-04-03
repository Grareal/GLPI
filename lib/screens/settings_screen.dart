import 'package:flutter/material.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _darkModeEnabled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
      ),
      body: AnimatedBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Sección de Cuenta
            _SettingsSectionHeader('Cuenta'),
            const SizedBox(height: 12),
            _SettingsTile(
              icon: Icons.person,
              title: 'Mi Perfil',
              subtitle: 'Ver y editar información personal',
              onTap: () {},
            ),
            const SizedBox(height: 8),
            _SettingsTile(
              icon: Icons.lock,
              title: 'Cambiar Contraseña',
              subtitle: 'Actualiza tu contraseña',
              onTap: () {},
            ),
            const SizedBox(height: 30),
            // Sección de Notificaciones
            _SettingsSectionHeader('Notificaciones'),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
              ),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                title: const Text('Notificaciones'),
                subtitle: const Text('Recibir notificaciones de la app'),
                value: _notificationsEnabled,
                onChanged: (value) {
                  setState(() => _notificationsEnabled = value);
                },
                activeThumbColor: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(height: 30),
            // Sección de Apariencia
            _SettingsSectionHeader('Apariencia'),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
              ),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                title: const Text('Modo Oscuro'),
                subtitle: const Text('Usa tema oscuro'),
                value: _darkModeEnabled,
                onChanged: (value) {
                  setState(() => _darkModeEnabled = value);
                },
                activeThumbColor: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(height: 30),
            // Sección de Ayuda
            _SettingsSectionHeader('Ayuda'),
            const SizedBox(height: 12),
            _SettingsTile(
              icon: Icons.help,
              title: 'Centro de Ayuda',
              subtitle: 'Preguntas frecuentes y soporte',
              onTap: () {},
            ),
            const SizedBox(height: 8),
            _SettingsTile(
              icon: Icons.info,
              title: 'Acerca de',
              subtitle: 'Versión y información de la app',
              onTap: () {},
            ),
            const SizedBox(height: 30),
            // Botón de cerrar sesión
            CustomButton(
              label: 'Cerrar Sesión',
              onPressed: () {
                Navigator.pushReplacementNamed(context, '/login');
              },
              backgroundColor: AppColors.error,
              icon: Icons.logout,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  final String title;

  const _SettingsSectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.darkText,
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primaryBlue),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onTap,
      ),
    );
  }
}
