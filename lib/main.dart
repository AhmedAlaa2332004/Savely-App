import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SavelyApp());
}

class SavelyApp extends StatelessWidget {
  const SavelyApp({super.key});

  @override

  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Savely',
      theme: AppTheme.darkTheme,
      home: const SplashScreen(), // ✅ دلوقتي تمام
    );
  }
}
