import 'dart:async';
import 'dart:io';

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
}

class _MemoryTokenStore implements TokenStore {
  _MemoryTokenStore(this.token);

  final String token;

  @override
  Future<void> save(String token) async {}

  @override
  Future<String?> read() async => token;

  @override
  Future<void> clear() async {}
}
