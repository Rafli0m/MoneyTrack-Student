import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'services/api_service.dart';
import 'widgets/retro_widgets.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  Intl.defaultLocale = 'id_ID';

  // Initialize the ApiService (loads saved token and configured base url)
  final api = ApiService();
  await api.init();

  Widget homeScreen = const LoginScreen();

  if (api.isAuthenticated) {
    try {
      // Verify token with backend
      await api.getUser();
      homeScreen = const MainShell();
    } on UnauthorizedException {
      // Token explicitly rejected (401): force re-login
      await api.logout();
      homeScreen = const LoginScreen();
    } catch (_) {
      // Offline or transient server error: preserve session rather than wiping token
      homeScreen = const MainShell();
    }
  }

  // Global 401 handler so expired sessions cleanly redirect to LoginScreen
  api.onUnauthorized = () {
    rootNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  };

  runApp(MoneyTrackApp(homeScreen: homeScreen));
}

class MoneyTrackApp extends StatelessWidget {
  final Widget homeScreen;

  const MoneyTrackApp({super.key, required this.homeScreen});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: 'MoneyTrack',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: RetroColors.bgRoot,
        primaryColor: RetroColors.yellow,
        colorScheme: ColorScheme.fromSeed(
          seedColor: RetroColors.yellow,
          primary: RetroColors.yellow,
          secondary: RetroColors.blue,
          surface: RetroColors.bgRoot,
        ),
        textTheme: ThemeData.light().textTheme.copyWith(
          bodyLarge: RetroTextStyles.body(),
          bodyMedium: RetroTextStyles.body(),
          titleLarge: RetroTextStyles.mono(fontWeight: FontWeight.bold),
        ),
        // Make standard dialogs and menus match retro borders
        dialogTheme: const DialogThemeData(
          backgroundColor: RetroColors.cream,
          shape: Border(
            top: BorderSide(color: RetroColors.black, width: 3),
            bottom: BorderSide(color: RetroColors.black, width: 3),
            left: BorderSide(color: RetroColors.black, width: 3),
            right: BorderSide(color: RetroColors.black, width: 3),
          ),
        ),
      ),
      home: homeScreen,
    );
  }
}
