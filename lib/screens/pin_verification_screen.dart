// lib/screens/pin_verification_screen.dart

import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/utils/app_theme.dart';
import 'package:athenkey/widgets/shake_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pinput/pinput.dart';
import 'package:provider/provider.dart';

class PinVerificationScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const PinVerificationScreen({
    super.key,
    this.title = 'Verify Your Identity',
    this.subtitle = 'Enter your passcode to continue',
    this.icon = Icons.shield_outlined,
  });

  @override
  State<PinVerificationScreen> createState() => _PinVerificationScreenState();
}

class _PinVerificationScreenState extends State<PinVerificationScreen> {
  final _pinController = TextEditingController();
  final _shakeKey = GlobalKey<ShakeWidgetState>();

  String? _errorMessage;
  bool _isVerifying = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _handlePinSubmit(String pin) async {
    // Hide keyboard
    FocusScope.of(context).unfocus();

    // Show verifying state
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    final authProvider = context.read<AuthProvider>();
    final result = await authProvider.verifyPassword(pin);

    if (mounted) {
      if (result.success) {
        // Success - navigate away
        Navigator.of(context).pop(true);
      } else {
        // Failed - show error and reset
        HapticFeedback.heavyImpact();
        _shakeKey.currentState?.shake();

        setState(() {
          _isVerifying = false;
          _pinController.clear();
          _errorMessage = result.message ?? 'Incorrect passcode';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _isVerifying ? null : () => Navigator.of(context).pop(false),
        ),
        title: const Text('Authentication Required'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spaceLarge),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Icon
                Container(
                  padding: const EdgeInsets.all(AppTheme.spaceLarge),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    size: AppTheme.iconXLarge,
                    color: theme.colorScheme.primary,
                  ),
                ),

                const SizedBox(height: AppTheme.spaceLarge),

                // Title
                Text(
                  widget.title,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: AppTheme.spaceSmall),

                // Subtitle
                Text(
                  widget.subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: AppTheme.spaceXLarge),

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
                          readOnly: true,
                          obscureText: true,
                          defaultPinTheme: _buildDefaultPinTheme(theme),
                          focusedPinTheme: _buildFocusedPinTheme(theme),
                          errorPinTheme: _errorMessage != null
                              ? _buildErrorPinTheme(theme)
                              : _buildFocusedPinTheme(theme),
                          onCompleted: _isVerifying ? null : _handlePinSubmit,
                        ),
                      ),
                      // Error message area - Fixed height
                      SizedBox(
                        height: 32,
                        child: _errorMessage != null
                            ? Padding(
                          padding: const EdgeInsets.only(top: 6.0),
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: theme.colorScheme.error,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        )
                            : null,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppTheme.spaceLarge),

                // Keypad OR Loading - SAME AS UNLOCK SCREEN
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
                        : _buildKeypad(theme),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PinTheme _buildDefaultPinTheme(ThemeData theme) {
    return PinTheme(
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
  }

  PinTheme _buildFocusedPinTheme(ThemeData theme) {
    return _buildDefaultPinTheme(theme).copyWith(
      decoration: _buildDefaultPinTheme(theme).decoration!.copyWith(
        border: Border(
          bottom: BorderSide(width: 3, color: theme.colorScheme.primary),
        ),
      ),
    );
  }

  PinTheme _buildErrorPinTheme(ThemeData theme) {
    return _buildDefaultPinTheme(theme).copyWith(
      decoration: _buildDefaultPinTheme(theme).decoration!.copyWith(
        border: Border(
          bottom: BorderSide(width: 3, color: theme.colorScheme.error),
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
        const SizedBox(height: AppTheme.spaceLarge),
        Text(
          'Verifying...',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: AppTheme.spaceSmall),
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
  Widget _buildKeypad(ThemeData theme) {
    return Column(
      key: const ValueKey('keypad'),
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['1', '2', '3']
              .map((e) => _KeypadButton(label: e, onPressed: () => _onKeypadTap(e)))
              .toList(),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['4', '5', '6']
              .map((e) => _KeypadButton(label: e, onPressed: () => _onKeypadTap(e)))
              .toList(),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['7', '8', '9']
              .map((e) => _KeypadButton(label: e, onPressed: () => _onKeypadTap(e)))
              .toList(),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 80, height: 80),
            _KeypadButton(label: '0', onPressed: () => _onKeypadTap('0')),
            _KeypadButton(
              child: Icon(
                Icons.backspace_outlined,
                size: 28,
                color: theme.colorScheme.onSurface,
              ),
              onPressed: _onBackspace,
            ),
          ],
        ),
      ],
    );
  }

  void _onKeypadTap(String value) {
    if (_isVerifying) return;
    HapticFeedback.lightImpact();
    if (_pinController.text.length < 4) {
      _pinController.text += value;
    }
  }

  void _onBackspace() {
    if (_isVerifying) return;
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