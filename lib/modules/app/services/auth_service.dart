import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:conecta_utsh/helpers/apis.dart';
import 'package:conecta_utsh/helpers/push_service.dart';
import 'package:conecta_utsh/modules/app/models/login_model.dart';
import 'package:conecta_utsh/modules/app/models/login_response_model.dart';
import 'package:conecta_utsh/modules/app/models/password_reset_model.dart';
import 'package:conecta_utsh/modules/app/models/register_model.dart';
import 'package:conecta_utsh/modules/app/services/token_store.dart';

class AuthService {
  AuthService({
    this.loginEndpoint,
    this.registerEndpoint,
    this.forgotPasswordEndpoint,
    this.verifyResetCodeEndpoint,
    this.resetPasswordEndpoint,
    HttpClient? client,
    TokenStore? tokenStore,
  }) : _client = client ?? HttpClient(),
       _tokenStore = tokenStore ?? SecureTokenStore();

  final Uri? loginEndpoint;
  final Uri? registerEndpoint;
  final Uri? forgotPasswordEndpoint;
  final Uri? verifyResetCodeEndpoint;
  final Uri? resetPasswordEndpoint;
  HttpClient? _client;
  final TokenStore _tokenStore;

  HttpClient get _httpClient => _client ??= HttpClient();

  Uri get _loginUri => loginEndpoint ?? Apis.login;
  Uri get _registerUri => registerEndpoint ?? Apis.register;
  Uri get _forgotPasswordUri => forgotPasswordEndpoint ?? Apis.forgotPassword;
  Uri get _verifyResetCodeUri =>
      verifyResetCodeEndpoint ?? Apis.verifyResetCode;
  Uri get _resetPasswordUri => resetPasswordEndpoint ?? Apis.resetPassword;

  Future<LoginResponseModel> login(LoginModel model) async {
    final responseBody = await _post(_loginUri, model.toJson());
    final decoded = jsonDecode(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('La respuesta de inicio no es válida.');
    }

    final response = LoginResponseModel.fromJson(decoded);
    if (!response.user.isStudent) {
      throw const UnsupportedUserRoleException();
    }

    await _tokenStore.save(response.token);
    PushService.establecerRol(response.user.role);
    unawaited(PushService.registrarToken(jwt: response.token));
    return response;
  }

  Future<LoginUserModel?> restaurarSesion() async {
    final token = await _tokenStore.read();
    if (token == null || token.isEmpty) return null;

    try {
      final response = await authenticatedRequest(
        method: 'GET',
        endpoint: Apis.authMe,
      );
      final decoded = _decodeResponse(
        response,
        'La respuesta del usuario no es válida.',
      );
      final rawUser = decoded['usuario'];
      if (rawUser is! Map<String, dynamic>) {
        throw const FormatException(
          'La respuesta no contiene un usuario válido.',
        );
      }

      final nombre = [
        rawUser['nombre'],
        rawUser['apellidoPaterno'],
        rawUser['apellidoMaterno'],
      ].whereType<String>().where((parte) => parte.trim().isNotEmpty).join(' ');
      final nombreCorto = [
        rawUser['nombre'],
        rawUser['apellidoPaterno'],
      ].whereType<String>().where((parte) => parte.trim().isNotEmpty).join(' ');

      final user = LoginUserModel.fromJson({
        'id': rawUser['id'] ?? rawUser['_id'],
        'nombre': nombre,
        'nombreCorto': nombreCorto,
        'correo': rawUser['correo'],
        'rol': rawUser['rol'],
        'carrera': rawUser['carrera'],
        'direccion': rawUser['direccion'],
      });

      if (!user.isStudent) {
        await logout();
        return null;
      }

      PushService.establecerRol(user.role);
      unawaited(PushService.registrarToken(jwt: token));
      return user;
    } on AuthApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await _tokenStore.clear();
        return null;
      }
      rethrow;
    }
  }

  Future<void> register(RegisterModel model) async {
    await _post(_registerUri, model.toJson());
  }

  Future<ForgotPasswordResponse> forgotPassword(
    ForgotPasswordRequest model,
  ) async {
    final responseBody = await _post(_forgotPasswordUri, model.toJson());
    if (responseBody.trim().isEmpty) return const ForgotPasswordResponse();
    return ForgotPasswordResponse.fromJson(
      _decodeResponse(
        responseBody,
        'La respuesta de recuperación no es válida.',
      ),
    );
  }

  Future<VerifyResetCodeResponse> verifyResetCode(
    VerifyResetCodeRequest model,
  ) async {
    final responseBody = await _post(_verifyResetCodeUri, model.toJson());
    if (responseBody.trim().isEmpty) {
      throw const FormatException(
        'La respuesta de verificación del código no es válida.',
      );
    }
    return VerifyResetCodeResponse.fromJson(
      _decodeResponse(
        responseBody,
        'La respuesta de verificación del código no es válida.',
      ),
    );
  }

  Future<ResetPasswordResponse> resetPassword(
    ResetPasswordRequest model,
  ) async {
    final responseBody = await _post(_resetPasswordUri, model.toJson());
    if (responseBody.trim().isEmpty) return const ResetPasswordResponse();
    return ResetPasswordResponse.fromJson(
      _decodeResponse(
        responseBody,
        'La respuesta de cambio de contraseña no es válida.',
      ),
    );
  }

  Future<Map<String, String>> authorizationHeaders() async {
    final token = await _tokenStore.read();
    if (token == null || token.isEmpty) {
      throw StateError('No hay una sesión activa para esta solicitud.');
    }
    return {HttpHeaders.authorizationHeader: 'Bearer $token'};
  }

  Future<void> logout() async {
    try {
      final token = await _tokenStore.read();
      if (token != null && token.isNotEmpty) {
        await authenticatedRequest(
          method: 'POST',
          endpoint: Apis.logout,
        ).timeout(const Duration(seconds: 5));
      }
    } catch (error) {
      log('No se pudo invalidar la sesión en el servidor.', error: error);
    } finally {
      PushService.limpiarSesionLocal();
      await _tokenStore.clear();
    }
  }

  Future<String> _post(Uri endpoint, Map<String, dynamic> body) async {
    return _sendRequest(method: 'POST', endpoint: endpoint, body: body);
  }

  Future<String> authenticatedRequest({
    required String method,
    required Uri endpoint,
    Map<String, dynamic>? body,
  }) async {
    final token = await _tokenStore.read();
    if (token == null || token.isEmpty) {
      throw StateError('No hay una sesión activa para esta solicitud.');
    }
    return _sendRequest(
      method: method,
      endpoint: endpoint,
      body: body,
      headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
    );
  }

  Future<String> _sendRequest({
    required String method,
    required Uri endpoint,
    Map<String, dynamic>? body,
    Map<String, String> headers = const {},
  }) async {
    final request = await _httpClient
        .openUrl(method, endpoint)
        .timeout(const Duration(seconds: 15));
    request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
    for (final header in headers.entries) {
      request.headers.set(header.key, header.value);
    }
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }

    final response = await request.close().timeout(const Duration(seconds: 15));
    final responseBody = await utf8.decoder
        .bind(response)
        .join()
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String? message;
      if (responseBody.isNotEmpty) {
        try {
          final decoded = jsonDecode(responseBody);
          if (decoded is Map) message = decoded['message']?.toString();
        } on FormatException {
          message = null;
        }
      }
      throw AuthApiException(
        statusCode: response.statusCode,
        message: message ?? response.reasonPhrase,
        retryAfterSeconds: _retryAfterSeconds(
          response.headers.value('retry-after'),
        ),
      );
    }

    return responseBody;
  }

  Map<String, dynamic> _decodeResponse(
    String responseBody,
    String errorMessage,
  ) {
    final decoded = jsonDecode(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(errorMessage);
    }
    return decoded;
  }

  int? _retryAfterSeconds(String? header) {
    if (header == null) return null;
    final seconds = int.tryParse(header);
    if (seconds != null) return seconds;
    try {
      final retryAt = HttpDate.parse(header);
      final remaining = retryAt.difference(DateTime.now()).inSeconds;
      return remaining > 0 ? remaining : 1;
    } on FormatException {
      return null;
    }
  }

  void close() {
    _client?.close(force: true);
    _client = null;
  }
}

class AuthApiException implements Exception {
  const AuthApiException({
    required this.statusCode,
    required this.message,
    this.retryAfterSeconds,
  });

  final int statusCode;
  final String message;
  final int? retryAfterSeconds;

  @override
  String toString() => 'AuthApiException($statusCode): $message';
}

class UnsupportedUserRoleException implements Exception {
  const UnsupportedUserRoleException();

  String get message => 'Esta aplicación es exclusiva para estudiantes.';

  @override
  String toString() => message;
}
