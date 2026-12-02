import 'package:material_ui/material_ui.dart';
import 'package:conecta_utsh/modules/app/components/home_components.dart';

class UserDrawer extends StatelessWidget {
  const UserDrawer({
    required this.name,
    required this.role,
    required this.onClose,
    required this.onSettings,
    required this.onLogout,
    required this.onOption,
    this.showStudentOptions = false,
    super.key,
  });

  final String name;
  final String role;
  final VoidCallback onClose;
  final VoidCallback onSettings;
  final VoidCallback onLogout;
  final ValueChanged<String> onOption;
  final bool showStudentOptions;

  static const _options = [
    (
      label: 'Mi perfil',
      icon: Icons.person_outline_rounded,
      studentOnly: false,
    ),
    (label: 'Empresas', icon: Icons.business_outlined, studentOnly: false),
    (
      label: 'Mis solicitudes',
      icon: Icons.assignment_outlined,
      studentOnly: true,
    ),
    (
      label: 'Mis citas',
      icon: Icons.calendar_month_outlined,
      studentOnly: false,
    ),
    (
      label: 'Mis empresas favoritas',
      icon: Icons.favorite_border_rounded,
      studentOnly: true,
    ),
    (
      label: 'Notificaciones',
      icon: Icons.notifications_outlined,
      studentOnly: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
              child: Row(
                children: [
                  UserAvatar(name: name, size: 54),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          role.isEmpty ? 'Usuario' : role,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar menú',
                    onPressed: onClose,
                    icon: Icon(
                      Icons.close_rounded,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                children: [
                  for (final option in _options)
                    if (showStudentOptions || !option.studentOnly)
                      _DrawerItem(
                        label: option.label,
                        icon: option.icon,
                        onTap: () => onOption(option.label),
                      ),
                  _DrawerItem(
                    label: 'Configuración',
                    icon: Icons.settings_outlined,
                    onTap: onSettings,
                  ),
                  _DrawerItem(
                    label: 'Cerrar sesión',
                    icon: Icons.logout_rounded,
                    color: colors.error,
                    onTap: onLogout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.label,
    required this.icon,
    required this.onTap,
    this.color,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final itemColor = color ?? colors.onSurface;
    return Tooltip(
      message: label,
      child: ListTile(
        visualDensity: const VisualDensity(vertical: -1),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: (color ?? colors.primary).withValues(alpha: .1),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: color ?? colors.primary),
        ),
        title: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: itemColor, fontWeight: FontWeight.w500),
        ),
        onTap: onTap,
      ),
    );
  }
}
