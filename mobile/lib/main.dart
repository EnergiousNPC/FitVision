import 'package:flutter/material.dart';

import 'screens/auth/login_screen.dart';
import 'services/api_service.dart';
import 'utils/app_theme.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  MyApp({super.key, ApiService? api}) : api = api ?? ApiService();

  final ApiService api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FitVision',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: LoginScreen(api: api),
    );
  }
}
