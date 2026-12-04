import 'dart:async';

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resize/resize.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:conecta_utsh/helpers/providers/providers.dart';
import 'package:conecta_utsh/helpers/style.dart';
import 'package:conecta_utsh/modules/app/screens/splash_screen.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';

import 'package:conecta_utsh/helpers/push_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('Mensaje en background: ${message.messageId}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  prefs = await SharedPreferences.getInstance();
  await AppSettings.getSettings();

  try {
    await PushService.initialize();
  } catch (error) {
    debugPrint('No se pudo inicializar el servicio push: $error');
  }

  runApp(const MainApp());
  unawaited(PushService.manejarNotificacionInicial());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Resize(
      builder: () => AnimatedBuilder(
        animation: AppSettings(),
        builder: (context, _) {
          final isDarkMode = Style.isDarkModeOn;
          return MaterialApp(
            navigatorKey: PushService.navigatorKey,
            debugShowCheckedModeBanner: false,
            themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
            theme: _buildTheme(Brightness.light),
            darkTheme: _buildTheme(Brightness.dark),
            home: const SplashScreen(),
          );
        },
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark
        ? AppSettings.primaryDarkColor
        : AppSettings.primaryLightColor;
    final secondary = isDark
        ? AppSettings.secondaryDarkColor
        : AppSettings.secondaryLightColor;
    final accent = isDark
        ? AppSettings.accentDarkColor
        : AppSettings.accentLightColor;
    final surface = isDark ? Style.backgroundDark : Style.background;
    final onSurface = isDark ? Style.txPrimaryDark : Style.txPrimary;
    final outline = isDark ? Style.subtleDark : Style.subtle;
    final error = isDark ? Style.errorDark : Style.error;
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          secondary: secondary,
          tertiary: accent,
          surface: surface,
          onSurface: onSurface,
          outline: outline,
          error: error,
          onError: Colors.white,
        );

    return ThemeData(
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: GoogleFonts.outfit().fontFamily,
      scaffoldBackgroundColor: surface,
      dividerColor: outline,
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? Style.backgroundCardDark
            : Style.backgroundCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: Style.getBorderRadius()),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : colorScheme.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary.withValues(alpha: .3)
              : outline.withValues(alpha: .45),
        ),
      ),
    );
  }
}
