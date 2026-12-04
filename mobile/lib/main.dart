import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'widgets/retro_widgets.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the ApiService (loads saved token and configured base url)
  final api = ApiService();
  await api.init();

  Widget homeScreen = const LoginScreen();

  if (api.isAuthenticated) {
    try {
      // Verify token with backend
      await api.getUser();
      homeScreen = const MainShell();
    } catch (_) {
      // If token is invalid or request fails, clear it and force login
      await api.logout();
    }
  }

  runApp(MoneyTrackApp(homeScreen: homeScreen));
}

class MoneyTrackApp extends StatelessWidget {
  final Widget homeScreen;

  const MoneyTrackApp({super.key, required this.homeScreen});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
