// lib/screens/setup_password_screen.dart

import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/widgets/pin_auth_view.dart';
import 'package:athenkey/widgets/shake_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SetupPasswordScreen extends StatefulWidget {
  const SetupPasswordScreen({super.key});

  @override
  State<SetupPasswordScreen> createState() => _SetupPasswordScreenState();
}

class _SetupPasswordScreenState extends State<SetupPasswordScreen> {
  final _pinController = TextEditingController();
  final _shakeKey = GlobalKey<ShakeWidgetState>();

  bool _isConfirming = false;
  String _firstPin = '';
  String? _errorMessage;
  bool _isLoading = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _submitPin(String pin) async {
    if (!_isConfirming) {
      // First step: Store the PIN and move to confirmation
      setState(() {
        _firstPin = pin;
        _isConfirming = true;
        _errorMessage = null;
        _pinController.clear();
      });
    } else {
      // Second step: Confirm the PIN
      if (pin == _firstPin) {
        setState(() {
          _isLoading = true;
          _errorMessage = null;
        });

        // The AuthWrapper will handle navigation after this completes.
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        await authProvider.setupMasterPassword(_firstPin);
      } else {
        // Pins do not match
        _shakeKey.currentState?.shake();
        setState(() {
          _errorMessage = "PINs do not match. Please start over.";
          _isConfirming = false;
          _firstPin = '';
          _pinController.clear();
        });
        // Briefly show error then reset
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _errorMessage = null);
        });
      }
    }
  }

  String _getTitleText() {
    if (_isLoading) {
      return 'Securing Your App';
    }
    return _isConfirming ? 'Confirm Your Passcode' : 'Create a 4-Digit Passcode';
  }

  String _getSubtitleText() {
    if (_isLoading) {
      return 'Please wait a moment...';
    }
    return _isConfirming
        ? 'Enter the same passcode again to verify.'
        : 'This will be used to encrypt your data.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea( // SafeArea avoids overlap with system notches and status bar
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _isLoading ? Icons.shield_moon_rounded : Icons.lock_person_rounded,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 24),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
                  child: Text(
                    _getTitleText(),
                    key: ValueKey(_getTitleText()),
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _getSubtitleText(),
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                SizedBox(
                  height: 492,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _isLoading
                        ? _buildLoadingView(theme)
                        : PinAuthenticationView(
                      key: const ValueKey('pin_view'),
                      shakeKey: _shakeKey,
                      pinController: _pinController,
                      onCompleted: _submitPin,
                      errorMessage: _errorMessage,
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingView(ThemeData theme) {
    return Column(
      key: const ValueKey('loading_view'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
        ),
        const SizedBox(height: 24),
        Text(
          'Encrypting your vault...',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}