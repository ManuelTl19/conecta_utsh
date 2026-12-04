class Apis {
  static const String baseUrl = 'http://192.168.137.1:3000';
  static final Uri login = Uri.parse('$baseUrl/api/auth/login');
  static final Uri logout = Uri.parse('$baseUrl/api/auth/logout');
  static final Uri register = Uri.parse('$baseUrl/api/auth/register');
  static final Uri forgotPassword = Uri.parse(
    '$baseUrl/api/auth/forgot-password',
  );
  static final Uri verifyResetCode = Uri.parse(
    '$baseUrl/api/auth/verify-reset-code',
  );
  static final Uri resetPassword = Uri.parse(
    '$baseUrl/api/auth/reset-password',
  );
  static final Uri citas = Uri.parse('$baseUrl/api/citas');
  static final Uri horariosDisponibles = Uri.parse(
    '$baseUrl/api/citas/horarios-disponibles',
  );
  static final Uri authMe = Uri.parse('$baseUrl/api/auth/me');
  static final Uri updateOwnProfile = Uri.parse('$baseUrl/api/usuarios/perfil');
  static final Uri deleteOwnProfile = Uri.parse('$baseUrl/api/usuarios/perfil');
  static final Uri changeOwnPassword = Uri.parse(
    '$baseUrl/api/usuarios/password',
  );
  static final Uri currentUser = authMe;
  static final Uri companies = Uri.parse('$baseUrl/api/empresas');
  static final Uri notifications = Uri.parse('$baseUrl/api/notificaciones');
  static final Uri dispositivoToken = Uri.parse('$baseUrl/api/dispositivos');
  static final Uri unreadNotifications = Uri.parse(
    '$baseUrl/api/notificaciones/no-leidas',
  );
  static final Uri markAllNotificationsRead = Uri.parse(
    '$baseUrl/api/notificaciones/leer-todas',
  );
  static final Uri favoritos = Uri.parse('$baseUrl/api/favoritos');
  static final Uri comentarios = Uri.parse('$baseUrl/api/comentarios');
  static final Uri solicitudes = Uri.parse('$baseUrl/api/solicitudes');
  static final Uri misSolicitudes = Uri.parse(
    '$baseUrl/api/solicitudes/mis-solicitudes',
  );

  static Uri favoritoPorEmpresa(String empresaId) =>
      Uri.parse('$baseUrl/api/favoritos/$empresaId');

  static Uri verificarFavorito(String empresaId) =>
      Uri.parse('$baseUrl/api/favoritos/$empresaId/verificar');

  static Uri comentariosEmpresa(String empresaId) => Uri.parse(
    '$baseUrl/api/comentarios?empresaId=${Uri.encodeQueryComponent(empresaId)}',
  );

  static Uri resumenComentarios(String empresaId) => Uri.parse(
    '$baseUrl/api/comentarios/empresa/${Uri.encodeComponent(empresaId)}/resumen',
  );

  static Uri miComentario(String empresaId) => Uri.parse(
    '$baseUrl/api/comentarios/empresa/${Uri.encodeComponent(empresaId)}/mi-comentario',
  );

  static Uri permisoComentario(String empresaId) => Uri.parse(
    '$baseUrl/api/comentarios/empresa/${Uri.encodeComponent(empresaId)}/puede-calificar',
  );

  static Uri comentario(String comentarioId) => Uri.parse(
    '$baseUrl/api/comentarios/${Uri.encodeComponent(comentarioId)}',
  );

  static Uri solicitud(String solicitudId) => solicitudes.replace(
    pathSegments: [...solicitudes.pathSegments, solicitudId],
  );

  static Uri estadoSolicitud(String solicitudId) => solicitudes.replace(
    pathSegments: [...solicitudes.pathSegments, solicitudId, 'estado'],
  );
}
