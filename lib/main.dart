import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ImpostorXApp());
}

class ImpostorXApp extends StatelessWidget {
  const ImpostorXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Impostor X',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkNeonTheme,
      home: const SplashScreen(),
    );
  }
}