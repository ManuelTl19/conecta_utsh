import 'package:material_ui/material_ui.dart';

class SolicitudBackButton extends StatelessWidget {
  const SolicitudBackButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 8, right: 4),
      child: Material(
        color: colors.surfaceContainerHigh.withValues(alpha: .82),
        borderRadius: BorderRadius.circular(15),
        child: IconButton(
          tooltip: 'Volver',
          onPressed: onPressed,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 17),
          color: colors.primary,
        ),
      ),
    );
  }
}
