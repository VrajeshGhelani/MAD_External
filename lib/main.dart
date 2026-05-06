import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/database/hive_service.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/theme_provider.dart';
import 'core/services/sync_service.dart';
import 'features/main_shell.dart';

void main() async {
  // Ensure Flutter engine bindings are initialized for async platform interactions
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive offline database, boxes and pre-populate dummy logs
  await HiveService.init();

  // Initialize Firebase safely for offline fallback
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization skipped or deferred: $e');
  }

  runApp(
    // Wrap application inside Riverpod's ProviderScope for global state management
    const ProviderScope(
      child: SmartCheckInApp(),
    ),
  );
}

class SmartCheckInApp extends ConsumerWidget {
  const SmartCheckInApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    // Initialize Sync Service and trigger initial sync on app start
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(syncServiceProvider).triggerSync();
    });

    return MaterialApp(
      title: 'Smart Event Check-In & Crowd Management',
      debugShowCheckedModeBanner: false,
      
      // Use premium Material 3 theme setups
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      
      home: const MainShell(),
    );
  }
}
