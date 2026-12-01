import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:conecta_utsh/helpers/assets.dart';
import 'package:conecta_utsh/helpers/navigation.dart';
import 'package:conecta_utsh/helpers/push_service.dart';
import 'package:conecta_utsh/helpers/providers/app_settings.dart';
import 'package:conecta_utsh/helpers/style.dart';
import 'package:conecta_utsh/modules/app/screens/dashboard_screen.dart';
import 'package:conecta_utsh/modules/app/screens/welcome_screen.dart';
import 'package:conecta_utsh/modules/app/services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _scaleAnimation = Tween<double>(
      begin: .9,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _navigationTimer = Timer(
      const Duration(milliseconds: 2200),
      _resolveInitialRoute,
    );
  }

  Future<void> _resolveInitialRoute() async {
    if (!mounted) return;

    final authService = AuthService();
    try {
      final user = await authService.restaurarSesion();
      if (!mounted) {
        authService.close();
        return;
      }

      if (user != null) {
        AppSettings.isSignedIn = true;
        AppSettings.loginDate = DateTime.now().toIso8601String();
        push(
          context,
          DashboardScreen(user: user, authService: authService),
          replace: true,
        );
        PushService.marcarNavegacionLista();
        return;
      }
    } catch (error) {
      debugPrint('No se pudo restaurar la sesión guardada: $error');
    }

    authService.close();
    if (!mounted) return;
    push(context, const WelcomeScreen(), replace: true);
    PushService.marcarNavegacionLista();
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Style.getPrimaryColor(), Style.getBackgroundColor()],
            stops: const [0, 1],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Image.asset(
                Assets.logo,
                width: MediaQuery.sizeOf(context).width * .68,
                fit: BoxFit.contain,
                semanticLabel: 'Conecta UTSH - Encuentra, Conecta, Crece',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
