import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:conecta_utsh/modules/app/models/login_model.dart';
import 'package:conecta_utsh/modules/app/services/auth_service.dart';
import 'package:conecta_utsh/modules/app/services/token_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recreates its HTTP client after close', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final receivedRequest = Completer<HttpRequest>();
    server.listen((request) async {
      receivedRequest.complete(request);
      request.response.write('ok');
      await request.response.close();
    });

    final service = AuthService(
      client: HttpClient(),
      tokenStore: _MemoryTokenStore('session-token'),
    );
    addTearDown(() async {
      service.close();
      await server.close(force: true);
    });

    service.close();
    final response = await service.authenticatedRequest(
      method: 'GET',
      endpoint: Uri(
        scheme: 'http',
        host: InternetAddress.loopbackIPv4.address,
        port: server.port,
        path: '/protected',
      ),
    );

    expect(response, 'ok');
    expect(
      (await receivedRequest.future).headers.value(
        HttpHeaders.authorizationHeader,
      ),
      'Bearer session-token',
    );
  });

  test('rejects a superadmin login without saving its token', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'message': 'ok',
          'token': 'superadmin-token',
          'usuario': {
            'id': 'user-id',
            'nombre': 'Admin',
            'correo': 'admin@example.com',
            'rol': 'superadmin',
          },
        }),
      );
      await request.response.close();
    });

    final tokenStore = _MemoryTokenStore(null);
    final service = AuthService(
      loginEndpoint: Uri(
        scheme: 'http',
        host: InternetAddress.loopbackIPv4.address,
        port: server.port,
        path: '/login',
      ),
      tokenStore: tokenStore,
    );
    addTearDown(() async {
      service.close();
      await server.close(force: true);
    });

    await expectLater(
      service.login(
        const LoginModel(email: 'admin@example.com', password: 'pass'),
      ),
      throwsA(isA<UnsupportedUserRoleException>()),
    );
    expect(await tokenStore.read(), isNull);
  });
}

class _MemoryTokenStore implements TokenStore {
  _MemoryTokenStore(this.token);

  String? token;

  @override
  Future<void> save(String token) async => this.token = token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> clear() async {}
}
