// lib/screens/auth_wrapper.dart

import 'package:athenkey/screens/main_screen.dart';
import 'package:athenkey/screens/setup_password_screen.dart';
import 'package:athenkey/screens/unlock_screen.dart';
import 'package:athenkey/services/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Wrapper widget that handles authentication state and shows the appropriate screen.
/// Shows MainScreen if authenticated, UnlockScreen if password is set, or SetupPasswordScreen for first-time users.
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        if (auth.isUnlocked) {
          return const MainScreen();
        }

        return FutureBuilder<bool>(
          future: auth.isAppConfigured(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.data == true) {
              return const UnlockScreen();
            } else {
              return const SetupPasswordScreen();
            }
          },
        );
      },
    );
  }
}