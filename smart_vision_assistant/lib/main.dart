import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_vision_assistant/config/theme.dart';
import 'package:smart_vision_assistant/ui/screens/splash_screen.dart';

void main() {
  runApp(const ProviderScope(child: SmartVisionApp()));
}

class SmartVisionApp extends StatelessWidget {
  const SmartVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Vision Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.premiumTheme,
      home: const SplashScreen(),
    );
  }
}
