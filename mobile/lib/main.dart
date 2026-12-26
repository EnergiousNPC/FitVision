import 'package:flutter/material.dart';

import 'screens/auth/login_screen.dart';
import 'services/api_service.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeController.instance.load();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  MyApp({super.key, ApiService? api}) : api = api ?? ApiService();

  final ApiService api;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'FitVision',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: LoginScreen(api: api),
        );
      },
    );
  }
}
