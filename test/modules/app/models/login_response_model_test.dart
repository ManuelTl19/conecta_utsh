import 'package:conecta_utsh/modules/app/models/login_response_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'shortName includes at most one surname when structured data exists',
    () {
      final user = LoginUserModel.fromJson({
        'id': 'user-id',
        'nombre': 'Ana María',
        'apellidoPaterno': 'Pérez',
        'apellidoMaterno': 'García',
        'correo': 'ana@example.com',
        'rol': 'estudiante',
      });

      expect(user.shortName, 'Ana María Pérez');
    },
  );

  test('shortName uses an explicit display name when supplied', () {
    final user = LoginUserModel.fromJson({
      'id': 'user-id',
      'nombre': 'Ana María Pérez García',
      'nombreCorto': 'Ana María Pérez',
      'correo': 'ana@example.com',
      'rol': 'estudiante',
    });

    expect(user.shortName, 'Ana María Pérez');
  });
}
