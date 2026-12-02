import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:conecta_utsh/helpers/apis.dart';
import 'package:conecta_utsh/modules/app/models/login_response_model.dart';
import 'package:conecta_utsh/modules/app/services/auth_service.dart';
import 'package:conecta_utsh/modules/app/services/token_store.dart';
import 'package:conecta_utsh/modules/resenas/services/resenas_service.dart';
import 'package:conecta_utsh/modules/solicitudes/screens/solicitud_detalle_screen.dart';
import 'package:conecta_utsh/modules/solicitudes/services/solicitudes_service.dart';
import 'package:conecta_utsh/helpers/providers/providers.dart';

class PushService {
  static const _notificationsPreferenceKey = 'settings_push_notifications';

  static const _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'Notificaciones',
    description: 'Avisos de solicitudes y citas de estadías',
    importance: Importance.max,
  );

  static final _fcm = FirebaseMessaging.instance;
  static final _localNotifications = FlutterLocalNotificationsPlugin();
  static final _tokenStore = SecureTokenStore();
  static final navigatorKey = GlobalKey<NavigatorState>();

  static StreamSubscription<String>? _tokenRefreshSubscription;
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;
  static StreamSubscription<RemoteMessage>? _openedSubscription;
  static bool _initialized = false;
  static bool _notificationsEnabled = true;
  static bool _navigationReady = false;
  static Map<String, dynamic>? _pendingNavigationData;
  static String? _userRole;

  static Future<void> initialize() async {
    if (_initialized) return;

    _notificationsEnabled = prefs.getBool(_notificationsPreferenceKey) ?? true;
    if (_notificationsEnabled) {
      await _fcm.requestPermission();
    }

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        _navegarDesdePayload(response.payload);
      },
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
      unawaited(_mostrarNotificacionLocal(message));
    });

    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _navegarDesdeMensaje,
    );

    _tokenRefreshSubscription = _fcm.onTokenRefresh.listen(
      (token) => unawaited(_registrarToken(token)),
      onError: (Object error) {
        debugPrint('No se pudo recibir la renovación del token FCM: $error');
      },
    );

    _initialized = true;
  }

  static Future<void> manejarNotificacionInicial() async {
    try {
      final mensaje = await _fcm.getInitialMessage();
      if (mensaje != null) {
        _navegarDesdeMensaje(mensaje);
      }

      final detalles = await _localNotifications
          .getNotificationAppLaunchDetails();
      if (detalles?.didNotificationLaunchApp ?? false) {
        _navegarDesdePayload(detalles?.notificationResponse?.payload);
      }
    } catch (error) {
      debugPrint('No se pudo procesar la notificación inicial: $error');
    }
  }

  static void marcarNavegacionLista() {
    _navigationReady = true;
    final datos = _pendingNavigationData;
    _pendingNavigationData = null;
    if (datos != null) {
      _programarNavegacion(datos);
    }
  }

  static void establecerRol(String role) {
    _userRole = role;
  }

  static void limpiarSesionLocal() {
    _userRole = null;
  }

  static Future<void> setNotificationsEnabled(bool enabled) async {
    if (_notificationsEnabled == enabled) return;

    final previousValue = _notificationsEnabled;
    final saved = await prefs.setBool(_notificationsPreferenceKey, enabled);
    if (!saved) {
      throw StateError('No se pudo guardar la preferencia de notificaciones.');
    }
    _notificationsEnabled = enabled;

    try {
      if (enabled) {
        await _fcm.requestPermission();
        final token = await _fcm.getToken();
        if (token != null && token.isNotEmpty) {
          await _solicitarDispositivo('POST', body: {'token': token});
        }
      } else {
        await _solicitarDispositivo('DELETE');
      }
    } catch (error) {
      _notificationsEnabled = previousValue;
      final restored = await prefs.setBool(
        _notificationsPreferenceKey,
        previousValue,
      );
      if (!restored) {
        throw StateError(
          'No se pudo revertir la preferencia de notificaciones tras el error: '
          '$error',
        );
      }
      rethrow;
    }
  }

  static Future<void> registrarToken({String? jwt}) async {
    if (!_notificationsEnabled) return;

    try {
      final token = await _fcm.getToken();
      if (token == null || token.isEmpty) return;
      await _registrarToken(token, jwt: jwt);
    } catch (error) {
      debugPrint('No se pudo registrar el token FCM: $error');
    }
  }

  static Future<void> eliminarToken({String? jwt}) async {
    try {
      await _solicitarDispositivo('DELETE', jwt: jwt);
    } catch (error) {
      debugPrint('No se pudo eliminar el token FCM del servidor: $error');
    } finally {
      _userRole = null;
    }
  }

  static Future<void> _registrarToken(String token, {String? jwt}) async {
    if (!_notificationsEnabled || token.isEmpty) return;

    try {
      await _solicitarDispositivo('POST', jwt: jwt, body: {'token': token});
    } catch (error) {
      debugPrint('No se pudo registrar el token FCM: $error');
    }
  }

  static Future<void> _solicitarDispositivo(
    String method, {
    String? jwt,
    Map<String, dynamic>? body,
  }) async {
    final accessToken = jwt ?? await _tokenStore.read();
    if (accessToken == null || accessToken.isEmpty) return;

    final client = HttpClient();
    try {
      final request = await client.openUrl(method, Apis.dispositivoToken);
      request.headers
        ..set(HttpHeaders.acceptHeader, ContentType.json.mimeType)
        ..set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');

      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }

      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'El servidor rechazó la operación del dispositivo '
          '(HTTP ${response.statusCode}).',
          uri: Apis.dispositivoToken,
        );
      }
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> _mostrarNotificacionLocal(RemoteMessage message) async {
    if (!_notificationsEnabled) return;

    try {
      final notification = message.notification;

      // El id debe caber en 32 bits
      final id =
          (message.messageId?.hashCode ??
              DateTime.now().millisecondsSinceEpoch) &
          0x7FFFFFFF;

      await _localNotifications.show(
        id: id,
        title: notification?.title ?? 'Nueva notificación',
        body: notification?.body ?? '',
        notificationDetails: NotificationDetails(
          // sin const
          android: AndroidNotificationDetails(
            // sin const
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        payload: jsonEncode(message.data),
      );
    } catch (error) {
      debugPrint('No se pudo mostrar la notificación local: $error');
    }
  }

  static void _navegarDesdeMensaje(RemoteMessage message) {
    _programarNavegacion(message.data);
  }

  static void _navegarDesdePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;

    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        _programarNavegacion(Map<String, dynamic>.from(decoded));
      }
    } on FormatException catch (error) {
      debugPrint('Los datos de navegación del push no son válidos: $error');
    }
  }

  static void _programarNavegacion(Map<String, dynamic> data) {
    if (!_navigationReady) {
      _pendingNavigationData = data;
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_abrirReferencia(data));
    });
  }

  static Future<void> _abrirReferencia(Map<String, dynamic> data) async {
    final tipo = data['tipo']?.toString().toLowerCase();
    final modelo = data['referenciaModelo']?.toString().toLowerCase();
    final referenciaId = data['referenciaId']?.toString();
    final navigator = navigatorKey.currentState;

    if (navigator == null) {
      _pendingNavigationData = data;
      return;
    }

    if (tipo == 'solicitud' || modelo == 'solicitud') {
      if (referenciaId == null || referenciaId.isEmpty) {
        debugPrint('El push de solicitud no incluye referenciaId.');
        return;
      }

      final authService = AuthService();
      try {
        await navigator.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => SolicitudDetalleScreen(
              solicitudId: referenciaId,
              service: SolicitudesService(authService: authService),
              resenasService: ResenasService(authService: authService),
              userRole: _userRole ?? 'estudiante',
            ),
          ),
        );
      } finally {
        authService.close();
      }
      return;
    }

    if (tipo == 'cita' || modelo == 'cita') {
      debugPrint(
        'TODO: navegar al detalle de cita cuando exista esa pantalla.',
      );
    }
  }
}
