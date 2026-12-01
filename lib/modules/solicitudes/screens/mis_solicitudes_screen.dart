import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:conecta_utsh/helpers/style.dart';
import 'package:conecta_utsh/modules/resenas/services/resenas_service.dart';
import 'package:conecta_utsh/modules/solicitudes/components/solicitud_back_button.dart';
import 'package:conecta_utsh/modules/solicitudes/components/solicitud_card.dart';
import 'package:conecta_utsh/modules/solicitudes/models/solicitud_model.dart';
import 'package:conecta_utsh/modules/solicitudes/models/resumen_solicitudes_model.dart';
import 'package:conecta_utsh/modules/solicitudes/services/solicitudes_service.dart';
import 'package:conecta_utsh/modules/solicitudes/screens/solicitud_detalle_screen.dart';
import 'package:conecta_utsh/utils/widgets/dialogs.dart';

class MisSolicitudesScreen extends StatefulWidget {
  const MisSolicitudesScreen({
    required this.service,
    required this.resenasService,
    required this.userRole,
    this.onSolicitudesUpdated,
    super.key,
  });

  final SolicitudesService service;
  final ResenasService resenasService;
  final String userRole;
  final Future<void> Function()? onSolicitudesUpdated;

  @override
  State<MisSolicitudesScreen> createState() => _MisSolicitudesScreenState();
}

class _MisSolicitudesScreenState extends State<MisSolicitudesScreen> {
  SolicitudCollectionModel? _data;
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.service.misSolicitudes();
      if (!mounted) return;
      setState(() {
        _data = result;
        _isLoading = false;
      });
    } on SolicitudesApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _openDetail(SolicitudModel solicitud) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SolicitudDetalleScreen(
          solicitudId: solicitud.id,
          service: widget.service,
          resenasService: widget.resenasService,
          userRole: widget.userRole,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _cancel(SolicitudModel solicitud) async {
    final confirmed = await Dialogs.showConfirmDialogDelete(
      context,
      title: 'Cancelar solicitud',
      message:
          '¿Deseas cancelar la solicitud para ${solicitud.empresa.name ?? 'esta empresa'}?',
      icon: Icons.cancel_outlined,
      confirmText: 'Cancelar solicitud',
      cancelText: 'Volver',
      confirmColor: Theme.of(context).colorScheme.error,
      cancelColor: Theme.of(context).colorScheme.surfaceContainerHigh,
    );
    if (confirmed != true) return;
    try {
      final result = await widget.service.cancelar(solicitud.id);
      await _load();
      await widget.onSolicitudesUpdated?.call();
      if (!mounted) return;
      await Dialogs.showSimpleDialog(
        context,
        title: 'Solicitud cancelada',
        message: result.message,
        icon: Icons.check_circle_outline_rounded,
        color: Style.getSuccessColor(),
      );
    } on SolicitudesApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Mis solicitudes'),
        centerTitle: true,
        leadingWidth: 62,
        leading: SolicitudBackButton(
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (_isLoading && _data == null) {
      return Center(child: CircularProgressIndicator(color: colors.primary));
    }
    if (_errorMessage != null && _data == null) {
      return _buildError(context, _errorMessage!);
    }

    final data = _data;
    final requests = data?.solicitudes ?? const <SolicitudModel>[];
    final active = requests.where((item) => item.estado.esActiva).toList();
    final history = requests.where((item) => item.estado.esHistorial).toList();
    final summary = data?.resumen;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          if (_errorMessage != null)
            _InlineError(message: _errorMessage!, onRetry: _load),
          if (summary != null) ...[
            _SummaryCard(summary: summary),
            const SizedBox(height: 24),
          ],
          if (requests.isEmpty && !_isLoading)
            Container(
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow.withValues(alpha: .86),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: .6),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: .1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.assignment_outlined,
                      size: 32,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Tu siguiente paso empieza aquí',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Cuando solicites una estadía, podrás seguir su avance desde esta pantalla.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          if (active.isNotEmpty) ...[
            _SectionHeading(
              title: 'En proceso',
              count: active.length,
              icon: Icons.timelapse_rounded,
            ),
            const SizedBox(height: 10),
            for (final request in active) ...[
              SolicitudCard(
                solicitud: request,
                onTap: () => _openDetail(request),
                onCancelar: request.estado.puedeCancelarEstudiante
                    ? () => _cancel(request)
                    : null,
              ),
              const SizedBox(height: 10),
            ],
          ],
          if (history.isNotEmpty) ...[
            const SizedBox(height: 16),
            _SectionHeading(
              title: 'Historial',
              count: history.length,
              icon: Icons.history_rounded,
            ),
            const SizedBox(height: 10),
            for (final request in history) ...[
              SolicitudCard(
                solicitud: request,
                onTap: () => _openDetail(request),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, String message) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: Style.getPaddingSymmetric(horizontal: 28, vertical: 36),
      children: [
        SizedBox(height: 90),
        Icon(Icons.error_outline_rounded, color: colors.error, size: 42),
        const SizedBox(height: 12),
        Text(
          'No se pudieron cargar tus solicitudes.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 6),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Center(
          child: FilledButton.tonal(
            onPressed: _load,
            child: const Text('Reintentar'),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final ResumenSolicitudesModel summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = summary.limiteSolicitudes > 0
        ? (summary.totalActivas / summary.limiteSolicitudes)
              .clamp(0.0, 1.0)
              .toDouble()
        : 0.0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.primary, colors.primary.withValues(alpha: .84)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: .14),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.onPrimary.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.track_changes_rounded,
                  color: colors.onPrimary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              SizedBox(
                width: 1,
                height: 48,
                child: ColoredBox(
                  color: colors.onPrimary.withValues(alpha: .24),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Resumen de estadías',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onPrimary.withValues(alpha: .86),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${summary.totalActivas}/${summary.limiteSolicitudes}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: colors.onPrimary.withValues(alpha: .2),
                    valueColor: AlwaysStoppedAnimation<Color>(colors.onPrimary),
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Icon(
                      summary.tieneEmpresaConfirmada
                          ? Icons.verified_rounded
                          : Icons.add_circle_outline_rounded,
                      color: colors.onPrimary.withValues(alpha: .9),
                      size: 14,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        summary.tieneEmpresaConfirmada
                            ? 'Empresa confirmada'
                            : '${summary.espaciosDisponibles} espacios disponibles',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onPrimary.withValues(alpha: .9),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.count,
    required this.icon,
  });

  final String title;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Icon(icon, size: 20, color: colors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            '$count',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: Style.getCircularBorderRadius(12),
      ),
      child: Row(
        children: [
          Expanded(child: Text(message)),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
