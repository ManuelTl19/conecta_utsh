import 'package:material_ui/material_ui.dart';
import 'package:conecta_utsh/modules/solicitudes/models/solicitud_estado.dart';

class SolicitudProgress extends StatelessWidget {
  const SolicitudProgress({required this.estado, super.key});

  final SolicitudEstado estado;

  static const _steps = [
    SolicitudEstado.registrada,
    SolicitudEstado.enProceso,
    SolicitudEstado.aceptada,
    SolicitudEstado.documentacionPendiente,
    SolicitudEstado.estadiaEnCurso,
    SolicitudEstado.finalizada,
  ];
  static const _descriptions = [
    'La solicitud se envió correctamente.',
    'La empresa está revisando tu perfil.',
    'La empresa confirmó tu estadía.',
    'Completa y entrega la documentación solicitada.',
    'Tu estadía se encuentra en curso.',
    'El proceso de estadía concluyó.',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = Theme.of(context).colorScheme;
    final currentIndex = _steps.indexOf(estado);
    final terminal =
        estado == SolicitudEstado.rechazada ||
        estado == SolicitudEstado.cancelada;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (terminal) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: colors.errorContainer.withValues(alpha: .72),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Icon(
                  estado == SolicitudEstado.rechazada
                      ? Icons.cancel_outlined
                      : Icons.block_outlined,
                  color: colors.error,
                  size: 20,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    estado == SolicitudEstado.rechazada
                        ? 'La solicitud fue rechazada.'
                        : 'La solicitud fue cancelada.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    currentIndex == _steps.length - 1
                        ? 'Proceso completado'
                        : 'Etapa ${currentIndex + 1} de ${_steps.length}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  estado.etiqueta,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        for (var index = 0; index < _steps.length; index++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 28,
                child: Column(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index < currentIndex
                            ? colors.primary
                            : index == currentIndex
                            ? colors.primary.withValues(alpha: .12)
                            : colors.surfaceContainerHighest,
                        border: Border.all(
                          color: index <= currentIndex
                              ? colors.primary
                              : colors.outlineVariant,
                          width: index == currentIndex ? 2 : 1,
                        ),
                      ),
                      child: Icon(
                        index < currentIndex
                            ? Icons.check_rounded
                            : index == currentIndex
                            ? Icons.circle
                            : Icons.circle_outlined,
                        size: index == currentIndex ? 9 : 14,
                        color: index <= currentIndex
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                    if (index < _steps.length - 1)
                      Container(
                        width: 1.5,
                        height: 28,
                        color: index < currentIndex
                            ? colors.primary.withValues(alpha: .72)
                            : colors.outlineVariant.withValues(alpha: .8),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _steps[index].etiqueta,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: index <= currentIndex
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                          fontWeight: index == currentIndex
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      if (index == currentIndex && !terminal) ...[
                        const SizedBox(height: 3),
                        Text(
                          _descriptions[index],
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
