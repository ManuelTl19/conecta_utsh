import 'package:material_ui/material_ui.dart';
import 'package:conecta_utsh/modules/solicitudes/models/solicitud_estado.dart';

class SolicitudEstadoChip extends StatelessWidget {
  const SolicitudEstadoChip({required this.estado, super.key});

  final SolicitudEstado estado;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = switch (estado) {
      SolicitudEstado.aceptada ||
      SolicitudEstado.finalizada ||
      SolicitudEstado.estadiaEnCurso => colors.primary,
      SolicitudEstado.rechazada => colors.error,
      SolicitudEstado.cancelada => colors.onSurfaceVariant,
      _ => colors.tertiary,
    };
    final icon = switch (estado) {
      SolicitudEstado.registrada => Icons.fiber_new_rounded,
      SolicitudEstado.enProceso => Icons.timelapse_rounded,
      SolicitudEstado.aceptada => Icons.check_circle_outline_rounded,
      SolicitudEstado.documentacionPendiente => Icons.description_outlined,
      SolicitudEstado.estadiaEnCurso => Icons.work_history_outlined,
      SolicitudEstado.finalizada => Icons.task_alt_rounded,
      SolicitudEstado.rechazada => Icons.cancel_outlined,
      SolicitudEstado.cancelada => Icons.block_outlined,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        border: Border.all(color: color.withValues(alpha: .18)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            estado.etiqueta,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
