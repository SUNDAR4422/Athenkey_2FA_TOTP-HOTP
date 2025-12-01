// lib/screens/unlock_screen.dart

import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/services/settings_provider.dart';
import 'package:athenkey/widgets/pin_auth_view.dart';
import 'package:athenkey/widgets/shake_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import 'package:pinput/pinput.dart';

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({super.key});

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  final TextEditingController _pinController = TextEditingController();
  final GlobalKey<ShakeWidgetState> _shakeKey = GlobalKey<ShakeWidgetState>();
  final LocalAuthentication _localAuth = LocalAuthentication();

  String? _errorMessage;
  DateTime? _lockoutEndTime;
  bool _isVerifying = false; // Track verification state

  @override
  void initState() {
    super.initState();
    _attemptBiometricUnlock();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _attemptBiometricUnlock() async {
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    if (!settings.isBiometricsEnabled) return;

    try {
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Please authenticate to unlock AthenKey',
        options: const AuthenticationOptions(biometricOnly: true),
      );

      if (didAuthenticate && mounted) {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final success = await authProvider.unlockWithBiometrics();
        if (!success && mounted) {
          setState(() => _errorMessage = 'Biometric unlock failed. Please use your passcode.');
        }
      }
    } catch (e) {
      // Biometric authentication not available or cancelled
    }
  }

  Future<void> _handlePinSubmit(String pin) async {
    // Show verifying state and hide keyboard
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    // Hide keyboard only
    FocusScope.of(context).unfocus();

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final result = await authProvider.unlockApp(pin);

    if (mounted) {
      if (result.success) {
        // Success - the AuthWrapper will handle navigation
        setState(() => _isVerifying = false);
      } else {
        // Failed - show error and reset
        HapticFeedback.heavyImpact();
        _shakeKey.currentState?.shake();

        setState(() {
          _isVerifying = false;
          _pinController.clear();
          _errorMessage = result.message;
          _lockoutEndTime = result.lockoutUntil;
        });
      }
    }
  }

  String _getDisplayMessage() {
    if (_lockoutEndTime != null && DateTime.now().isBefore(_lockoutEndTime!)) {
      final remaining = _lockoutEndTime!.difference(DateTime.now());
      if (remaining.inMinutes > 0) {
        return 'Locked for ${remaining.inMinutes + 1} minute(s)';
      } else {
        return 'Locked for ${remaining.inSeconds} second(s)';
      }
    }
    return _errorMessage ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = Provider.of<SettingsProvider>(context);

    // PIN theme configuration
    final defaultPinTheme = PinTheme(
      width: 60,
      height: 64,
      textStyle: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            width: 3,
            color: theme.colorScheme.onSurface.withOpacity(0.3),
          ),
        ),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        border: Border(bottom: BorderSide(width: 3, color: theme.colorScheme.primary)),
      ),
    );

    final errorPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        border: Border(bottom: BorderSide(width: 3, color: theme.colorScheme.error)),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_person_rounded,
                  size: 64,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  'Welcome Back',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter your passcode to unlock',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 48),

                // PIN Input - FIXED POSITION
                SizedBox(
                  height: 100,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ShakeWidget(
                        key: _shakeKey,
                        child: Pinput(
                          length: 4,
                          controller: _pinController,
                          readOnly: _isVerifying, // Disable input while verifying
                          obscureText: true,
                          defaultPinTheme: defaultPinTheme,
                          focusedPinTheme: focusedPinTheme,
                          errorPinTheme: errorPinTheme,
                          onCompleted: _isVerifying ? null : _handlePinSubmit,
                        ),
                      ),
                      // Error/Status message area - Fixed height
                      SizedBox(
                        height: 32,
                        child: _errorMessage != null
                            ? Padding(
                          padding: const EdgeInsets.only(top: 12.0),
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: theme.colorScheme.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                            : null,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Verifying State OR Keypad - Animated Transition
                SizedBox(
                  height: 368, // Fixed height for keypad area
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.8, end: 1.0).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: _isVerifying
                        ? _buildVerifyingState(theme)
                        : _buildKeypad(theme, settings),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Verifying state - replaces keypad
  Widget _buildVerifyingState(ThemeData theme) {
    return Column(
      key: const ValueKey('verifying'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
          strokeWidth: 3,
        ),
        const SizedBox(height: 24),
        Text(
          'Verifying...',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Please wait',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
          ),
        ),
      ],
    );
  }

  // Keypad builder
  Widget _buildKeypad(ThemeData theme, SettingsProvider settings) {
    return Column(
      key: const ValueKey('keypad'),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['1', '2', '3']
              .map((e) => _KeypadButton(label: e, onPressed: () => _onKeypadTap(e)))
              .toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['4', '5', '6']
              .map((e) => _KeypadButton(label: e, onPressed: () => _onKeypadTap(e)))
              .toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['7', '8', '9']
              .map((e) => _KeypadButton(label: e, onPressed: () => _onKeypadTap(e)))
              .toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _KeypadButton(
              child: settings.isBiometricsEnabled
                  ? Icon(Icons.fingerprint, size: 32, color: theme.colorScheme.primary)
                  : null,
              onPressed: settings.isBiometricsEnabled ? _attemptBiometricUnlock : null,
            ),
            _KeypadButton(label: '0', onPressed: () => _onKeypadTap('0')),
            _KeypadButton(
              child: Icon(Icons.backspace_outlined, size: 28, color: theme.colorScheme.onSurface),
              onPressed: _onBackspace,
            ),
          ],
        ),
      ],
    );
  }

  void _onKeypadTap(String value) {
    if (_isVerifying) return; // Prevent input while verifying
    HapticFeedback.lightImpact();
    if (_pinController.text.length < 4) {
      _pinController.text += value;
    }
  }

  void _onBackspace() {
    if (_isVerifying) return; // Prevent input while verifying
    HapticFeedback.lightImpact();
    if (_pinController.text.isNotEmpty) {
      _pinController.text = _pinController.text.substring(0, _pinController.text.length - 1);
    }
  }
}

// Keypad button widget
class _KeypadButton extends StatelessWidget {
  final String? label;
  final Widget? child;
  final VoidCallback? onPressed;

  const _KeypadButton({this.label, this.child, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      height: 80,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          splashColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
          highlightColor: Theme.of(context).colorScheme.primary.withOpacity(0.05),
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Center(
            child: child ?? (label != null
                ? Text(label!, style: Theme.of(context).textTheme.headlineLarge)
                : null),
          ),
        ),
      ),
    );
  }
}