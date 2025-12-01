// lib/widgets/pin_auth_view.dart

import 'package:athenkey/widgets/shake_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pinput/pinput.dart';

/// A complete, self-contained PIN entry view with PIN boxes and a custom keypad.
class PinAuthenticationView extends StatefulWidget {
  final GlobalKey<ShakeWidgetState> shakeKey;
  final TextEditingController pinController;
  final bool showBiometricButton;
  final VoidCallback? onBiometricPressed;
  final ValueChanged<String> onCompleted;
  final String? errorMessage;

  const PinAuthenticationView({
    super.key,
    required this.shakeKey,
    required this.pinController,
    required this.onCompleted,
    this.showBiometricButton = false,
    this.onBiometricPressed,
    this.errorMessage,
  });

  @override
  State<PinAuthenticationView> createState() => _PinAuthenticationViewState();
}

class _PinAuthenticationViewState extends State<PinAuthenticationView> {
  void _onKeypadTap(String value) {
    HapticFeedback.lightImpact();
    if (widget.pinController.text.length < 4) {
      widget.pinController.text += value;
    }
  }

  void _onBackspace() {
    HapticFeedback.lightImpact();
    if (widget.pinController.text.isNotEmpty) {
      widget.pinController.text =
          widget.pinController.text.substring(0, widget.pinController.text.length - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Underlined style theme for the PIN input boxes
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          height: 100,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ShakeWidget(
                key: widget.shakeKey,
                child: Pinput(
                  length: 4,
                  controller: widget.pinController,
                  readOnly: true,
                  obscureText: true,
                  defaultPinTheme: defaultPinTheme,
                  focusedPinTheme: focusedPinTheme,
                  errorPinTheme: errorPinTheme,
                  onCompleted: widget.onCompleted,
                ),
              ),
              SizedBox(
                height: 32,
                child: widget.errorMessage != null
                    ? Padding(
                    padding: const EdgeInsets.only(top: 12.0),
                    child: Text(widget.errorMessage!,
                        style: TextStyle(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.bold)))
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _buildKeypad(theme),
      ],
    );
  }

  Widget _buildKeypad(ThemeData theme) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['1', '2', '3'].map((e) => _KeypadButton(label: e, onPressed: () => _onKeypadTap(e))).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['4', '5', '6'].map((e) => _KeypadButton(label: e, onPressed: () => _onKeypadTap(e))).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['7', '8', '9'].map((e) => _KeypadButton(label: e, onPressed: () => _onKeypadTap(e))).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _KeypadButton(
              child: widget.showBiometricButton
                  ? Icon(Icons.fingerprint, size: 32, color: theme.colorScheme.primary)
                  : null,
              onPressed: widget.showBiometricButton ? widget.onBiometricPressed : null,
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
}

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