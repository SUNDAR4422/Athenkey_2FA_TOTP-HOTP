// lib/main.dart

import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/services/home_provider.dart';
import 'package:athenkey/services/settings_provider.dart';
import 'package:athenkey/utils/app_theme.dart';
import 'package:athenkey/utils/initial_router.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:athenkey/screens/main_screen.dart';
import 'package:athenkey/screens/add_account_screen.dart';
import 'package:athenkey/screens/qr_scanner_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Create and initialize settings provider before app renders
  final settingsProvider = SettingsProvider();
  await settingsProvider.loadSettings();

  runApp(AthenKeyApp(settingsProvider: settingsProvider));
}

class AthenKeyApp extends StatelessWidget {
  final SettingsProvider settingsProvider;

  const AthenKeyApp({
    super.key,
    required this.settingsProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => HomeProvider()),
        // Use .value constructor for pre-initialized provider
        ChangeNotifierProvider<SettingsProvider>.value(value: settingsProvider),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settingsProvider, child) {
          return MaterialApp(
            title: 'AthenKey',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: settingsProvider.themeMode,
            debugShowCheckedModeBanner: false,
            initialRoute: '/',
            routes: {
              '/': (context) => const InitialRouter(),
              '/main': (context) => const MainScreen(),
              '/add-account': (context) => const AddAccountScreen(),
              '/qr-scanner': (context) => const QrScannerScreen(),
            },
          );
        },
      ),
    );
  }
}