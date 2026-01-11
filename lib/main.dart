import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/config/app_config.dart';
import 'core/routing/app_router.dart';
import 'core/storage/local_database.dart';
import 'core/theme/app_theme.dart';
import 'presentation/providers/theme_provider.dart';

/// Main entry point of the Error Notebook application
/// 
/// Initializes:
/// - Hive for local storage
/// - App configuration
/// - Local database
/// - Theme system
/// - Routing
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive for local database
  await Hive.initFlutter();
  
  // Initialize app configuration
  await AppConfig.initialize();
  
  // Initialize local database boxes
  await LocalDatabase.initialize();
  
  runApp(
    const ProviderScope(
      child: ErrorNotebookApp(),
    ),
  );
}

/// Root widget of the application
/// 
/// Wraps the app with:
/// - Theme provider for dark/light mode
/// - Router for navigation
class ErrorNotebookApp extends ConsumerWidget {
  const ErrorNotebookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Error Notebook',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
