import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:conecta_utsh/modules/resenas/screens/comentarios_empresa_screen.dart';
import 'package:conecta_utsh/modules/resenas/services/resenas_service.dart';
import 'package:conecta_utsh/modules/solicitudes/components/solicitud_back_button.dart';
import 'package:conecta_utsh/modules/solicitudes/components/solicitud_progress.dart';
import 'package:conecta_utsh/modules/solicitudes/models/solicitud_estado.dart';
import 'package:conecta_utsh/modules/solicitudes/models/solicitud_model.dart';
import 'package:conecta_utsh/modules/solicitudes/services/solicitudes_service.dart';

class SolicitudDetalleScreen extends StatefulWidget {
  const SolicitudDetalleScreen({
    required this.solicitudId,
    required this.service,
    required this.resenasService,
    required this.userRole,
    super.key,
  });

  final String solicitudId;
  final SolicitudesService service;
  final ResenasService resenasService;
  final String userRole;

  @override
  State<SolicitudDetalleScreen> createState() => _SolicitudDetalleScreenState();
}

class _SolicitudDetalleScreenState extends State<SolicitudDetalleScreen> {
  SolicitudModel? _solicitud;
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
      final request = await widget.service.obtenerPorId(widget.solicitudId);
      if (!mounted) return;
      setState(() {
        _solicitud = request;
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

  Future<void> _openReview(SolicitudModel request) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text('Reseñas de ${request.empresa.name ?? 'la empresa'}'),
          ),
          body: ComentariosEmpresaScreen(
            empresaId: request.empresa.id,
            userRole: widget.userRole,
            service: widget.resenasService,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Detalle de solicitud'),
        centerTitle: true,
        leadingWidth: 62,
        leading: SolicitudBackButton(
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      body: _isLoading && _solicitud == null
          ? Center(child: CircularProgressIndicator(color: colors.primary))
          : _errorMessage != null && _solicitud == null
          ? _buildError(context)
          : _solicitud == null
          ? const SizedBox.shrink()
          : _buildRequest(context, _solicitud!),
    );
  }

  Widget _buildError(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, color: colors.error, size: 42),
            const SizedBox(height: 12),
            Text(_errorMessage ?? 'No se pudo abrir la solicitud.'),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: _load,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequest(BuildContext context, SolicitudModel request) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final company = request.empresa;
    final registrar = request.registradoPor;
    final registrarLabel = registrar == null
        ? 'No disponible'
        : const {
            'admin',
            'administrador',
          }.contains(registrar.rol?.toLowerCase())
        ? 'Registrada por el área de estadías'
        : registrar.nombreCompleto.isEmpty
        ? 'No disponible'
        : registrar.nombreCompleto;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          if (_isLoading) const LinearProgressIndicator(),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.primary, colors.primary.withValues(alpha: .82)],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withValues(alpha: .2),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.onPrimary.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: colors.onPrimary.withValues(alpha: .2),
                        ),
                      ),
                      child: Icon(
                        Icons.business_center_rounded,
                        color: colors.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        'SEGUIMIENTO DE ESTADÍA',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onPrimary.withValues(alpha: .82),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: colors.onPrimary.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: colors.onPrimary.withValues(alpha: .24),
                        ),
                      ),
                      child: Text(
                        request.estado.etiqueta,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  company.name?.trim().isNotEmpty == true
                      ? company.name!
                      : 'Empresa no disponible',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 15,
                      color: colors.onPrimary.withValues(alpha: .82),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Registrada el ${DateFormat('dd/MM/yyyy').format(request.fechaRegistro.toLocal())}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onPrimary.withValues(alpha: .88),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _DetailSection(
            title: 'Avance del proceso',
            icon: Icons.route_rounded,
            child: SolicitudProgress(estado: request.estado),
          ),
          const SizedBox(height: 14),
          _DetailSection(
            title: 'Sobre la empresa',
            icon: Icons.apartment_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (company.description?.trim().isNotEmpty == true)
                  Text(
                    company.description!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.5,
                    ),
                  )
                else
                  Text(
                    'La empresa no ha agregado una descripción.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                if (company.requirements.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    'Requisitos',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final requirement in company.requirements)
                    _RequirementItem(requirement: requirement),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _DetailSection(
            title: 'Contacto y ubicación',
            icon: Icons.place_outlined,
            child: Column(
              children: [
                if (company.contact.email?.trim().isNotEmpty == true)
                  _DetailValue(
                    label: 'Correo electrónico',
                    value: company.contact.email!,
                    icon: Icons.mail_outline_rounded,
                  ),
                if (company.contact.phone?.trim().isNotEmpty == true)
                  _DetailValue(
                    label: 'Teléfono',
                    value: company.contact.phone!,
                    icon: Icons.phone_outlined,
                  ),
                if (company.location.address?.trim().isNotEmpty == true)
                  _DetailValue(
                    label: 'Dirección',
                    value: company.location.address!,
                    icon: Icons.location_on_outlined,
                  ),
                if (company.contact.email?.trim().isNotEmpty != true &&
                    company.contact.phone?.trim().isNotEmpty != true &&
                    company.location.address?.trim().isNotEmpty != true)
                  Text(
                    'No hay información de contacto disponible.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _DetailSection(
            title: 'Datos de la solicitud',
            icon: Icons.assignment_outlined,
            child: Column(
              children: [
                _DetailValue(
                  label: 'Origen',
                  value: request.origen?.etiqueta ?? 'No especificado',
                  icon: Icons.source_outlined,
                ),
                _DetailValue(
                  label: 'Registrada por',
                  value: registrarLabel,
                  icon: Icons.person_outline_rounded,
                ),
                _DetailValue(
                  label: 'Fecha de registro',
                  value: DateFormat('dd/MM/yyyy HH:mm')
                      .format(request.fechaRegistro.toLocal()),
                  icon: Icons.event_available_outlined,
                ),
                _DetailValue(
                  label: 'Última actualización',
                  value: DateFormat('dd/MM/yyyy HH:mm')
                      .format(request.fechaActualizacion.toLocal()),
                  icon: Icons.update_rounded,
                ),
                if (request.observaciones.trim().isNotEmpty)
                  _DetailValue(
                    label: 'Observaciones',
                    value: request.observaciones,
                    icon: Icons.notes_rounded,
                  ),
              ],
            ),
          ),
          if (request.estado == SolicitudEstado.finalizada) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => _openReview(request),
              icon: const Icon(Icons.star_outline_rounded),
              label: const Text('Calificar empresa'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow.withValues(alpha: .9),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .6)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: .035),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: colors.primary),
              const SizedBox(width: 9),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          child,
        ],
      ),
    );
  }
}

class _RequirementItem extends StatelessWidget {
  const _RequirementItem({required this.requirement});

  final String requirement;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 17,
            color: colors.primary,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              requirement,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailValue extends StatelessWidget {
  const _DetailValue({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: colors.primary),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
