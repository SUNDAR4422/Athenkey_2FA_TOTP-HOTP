// lib/screens/session_lock_screen.dart

import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/services/settings_provider.dart';
import 'package:athenkey/utils/app_theme.dart';
import 'package:athenkey/utils/app_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

class SessionLockScreen extends StatefulWidget {
  const SessionLockScreen({super.key});

  @override
  State<SessionLockScreen> createState() => _SessionLockScreenState();
}

class _SessionLockScreenState extends State<SessionLockScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    // Show the session expired dialog immediately when this screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _showSessionExpiredDialog(context);
      }
    });
  }

  Future<void> _showSessionExpiredDialog(BuildContext context) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          ),
          contentPadding: const EdgeInsets.fromLTRB(
            AppTheme.spaceLarge,
            AppTheme.spaceLarge,
            AppTheme.spaceLarge,
            AppTheme.spaceSmall,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(AppTheme.spaceMedium),
                decoration: BoxDecoration(
                  color: Theme.of(dialogContext).colorScheme.errorContainer.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.timer_off_outlined,
                  size: AppTheme.iconXLarge,
                  color: Theme.of(dialogContext).colorScheme.error,
                ),
              ),

              const SizedBox(height: AppTheme.spaceMedium),

              // Title
              Text(
                'Session Timed Out',
                textAlign: TextAlign.center,
                style: Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: AppTheme.spaceSmall),

              // Subtitle
              Text(
                'For your security, please re-authenticate to continue.',
                textAlign: TextAlign.center,
                style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),

          // Buttons
          actions: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.spaceMedium,
                0,
                AppTheme.spaceMedium,
                AppTheme.spaceMedium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Primary button - Stay Logged In
                  FilledButton.icon(
                    icon: const Icon(Icons.lock_open_rounded, size: 20),
                    label: const Text('Stay Logged In'),
                    onPressed: () async {
                      HapticFeedback.mediumImpact();
                      final bool didAuth = await _authenticateForSessionRenewal(context);
                      if (didAuth && dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      }
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppTheme.spaceSmall),

                  // Secondary button - Lock & Exit
                  OutlinedButton.icon(
                    icon: const Icon(Icons.exit_to_app_rounded, size: 20),
                    label: const Text('Lock & Exit'),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      context.read<AuthProvider>().lockApp();
                      SystemNavigator.pop();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                      ),
                      side: BorderSide(
                        color: Theme.of(dialogContext).colorScheme.outline,
                        width: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          actionsPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  Future<bool> _authenticateForSessionRenewal(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    bool didAuth = false;

    // Try biometric authentication first if enabled
    if (settings.isBiometricsEnabled) {
      try {
        didAuth = await _localAuth.authenticate(
          localizedReason: 'Please authenticate to continue your session',
          options: const AuthenticationOptions(
            biometricOnly: true,
            stickyAuth: true,
          ),
        );
      } catch (e) {
        // Biometric authentication not available or cancelled
        didAuth = false;
      }
    }

    // Fallback to PIN if biometrics failed or not enabled
    if (!didAuth && mounted) {
      didAuth = await AppWidgets.showPinVerification(
        context,
        title: 'Session Expired',
        subtitle: 'Re-enter your passcode to continue',
        icon: Icons.timer_off_outlined,
      );

      if (didAuth && mounted) {
        final authProvider = context.read<AuthProvider>();
        authProvider.setUnlockedState(true);
      }
    }

    return didAuth;
  }

  @override
  Widget build(BuildContext context) {
    // Return transparent scaffold since the dialog shows immediately
    return const Scaffold(
      backgroundColor: Colors.transparent,
      body: SizedBox.shrink(),
    );
  }
}