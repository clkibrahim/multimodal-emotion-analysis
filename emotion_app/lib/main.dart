import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/record/providers/record_provider.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/record/screens/home_screen.dart';
import 'features/record/screens/recording_screen.dart';
import 'features/analysis/screens/analyzing_screen.dart';
import 'features/analysis/screens/result_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RecordProvider()),
      ],
      child: const EmotionApp(),
    ),
  );
}

class EmotionApp extends StatelessWidget {
  const EmotionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ses Duygu Analizi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/splash',
      routes: {
        '/': (context) => const HomeScreen(),
        '/splash': (context) => const SplashScreen(),
        '/recording': (context) => const RecordingScreen(),
        '/analyzing': (context) => const AnalyzingScreen(),
        '/result': (context) => const ResultScreen(),
      },
    );
  }
}
