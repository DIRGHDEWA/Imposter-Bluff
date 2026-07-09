import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // NEW IMPORT
import 'firebase_options.dart'; // NEW IMPORT
import 'core/services/settings_manager.dart';
import 'core/services/stats_manager.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // NEW: Boot up the Firebase Server connection
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await SettingsManager.init();
  await StatsManager.init(); // NEW: Load our stats!

  runApp(const ImpostorXApp());
}

class ImpostorXApp extends StatelessWidget {
  const ImpostorXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Impostor Bluff',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkNeonTheme,
      home: const SplashScreen(),
    );
  }
}