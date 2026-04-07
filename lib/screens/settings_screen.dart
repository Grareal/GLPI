import 'package:flutter/material.dart';

import '../services/index.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF171C24) : Colors.white;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuracion'),
      ),
      body: AnimatedBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const AppHeroHeader(
              title: 'Configuracion de la app',
              subtitle:
                  'Administra preferencias generales, apariencia y accesos rapidos del sistema.',
              icon: Icons.settings_outlined,
            ),
            const SizedBox(height: 24),
            _SettingsSectionHeader('Cuenta'),
            const SizedBox(height: 12),
            _SettingsTile(
              icon: Icons.person,
              title: 'Mi Perfil',
              subtitle: 'Ver y editar informacion personal',
              onTap: () {},
            ),
            const SizedBox(height: 8),
            _SettingsTile(
              icon: Icons.lock,
              title: 'Cambiar Contrasena',
              subtitle: 'Actualiza tu contrasena',
              onTap: () {},
            ),
            const SizedBox(height: 30),
            _SettingsSectionHeader('Notificaciones'),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: surfaceColor,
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
            _SettingsSectionHeader('Apariencia'),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: surfaceColor,
              ),
              child: ValueListenableBuilder<ThemeMode>(
                valueListenable: ThemeService.instance.themeMode,
                builder: (context, themeMode, _) {
                  return SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    title: const Text('Modo Oscuro'),
                    subtitle: const Text(
                      'Guarda tu preferencia incluso al cerrar la app',
                    ),
                    value: themeMode == ThemeMode.dark,
                    onChanged: (value) async {
                      await ThemeService.instance.toggleDarkMode(value);
                    },
                    activeThumbColor: AppColors.primaryBlue,
                  );
                },
              ),
            ),
            const SizedBox(height: 30),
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
              subtitle: 'Version e informacion de la app',
              onTap: () {},
            ),
            const SizedBox(height: 30),
            CustomButton(
              label: 'Cerrar Sesion',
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
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).textTheme.titleLarge?.color,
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
        color: Theme.of(context).cardColor,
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
