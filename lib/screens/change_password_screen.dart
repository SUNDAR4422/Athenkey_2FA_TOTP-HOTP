// lib/screens/change_password_screen.dart

import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/widgets/shake_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:pinput/pinput.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> with TickerProviderStateMixin {
  final _currentPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  final _currentPinShakeKey = GlobalKey<ShakeWidgetState>();
  final _newPinShakeKey = GlobalKey<ShakeWidgetState>();
  final _confirmPinShakeKey = GlobalKey<ShakeWidgetState>();

  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  int _currentStep = 0; // 0: Current, 1: New, 2: Confirm
  String? _errorMessage;
  bool _isVerifying = false;
  String _newPin = '';

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
    _slideController.forward();
  }

  @override
  void dispose() {
    _currentPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _handleCurrentPinSubmit(String pin) async {
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    final authProvider = context.read<AuthProvider>();
    final result = await authProvider.verifyPassword(pin);

    if (mounted) {
      if (result.success) {
        await _slideController.reverse();
        setState(() {
          _isVerifying = false;
          _currentStep = 1;
          _errorMessage = null;
        });
        await _slideController.forward();
      } else {
        HapticFeedback.heavyImpact();
        _currentPinShakeKey.currentState?.shake();
        setState(() {
          _isVerifying = false;
          _currentPinController.clear();
          _errorMessage = result.message ?? 'Incorrect passcode';
        });
      }
    }
  }

  Future<void> _handleNewPinSubmit(String pin) async {
    if (pin == _currentPinController.text) {
      HapticFeedback.heavyImpact();
      _newPinShakeKey.currentState?.shake();
      setState(() {
        _newPinController.clear();
        _errorMessage = 'New passcode must be different';
      });
      return;
    }

    await _slideController.reverse();
    setState(() {
      _newPin = pin;
      _currentStep = 2;
      _errorMessage = null;
    });
    await _slideController.forward();
  }

  Future<void> _handleConfirmPinSubmit(String pin) async {
    if (pin != _newPin) {
      HapticFeedback.heavyImpact();
      _confirmPinShakeKey.currentState?.shake();
      setState(() {
        _confirmPinController.clear();
        _errorMessage = 'Passcodes do not match';
      });
      return;
    }

    setState(() => _isVerifying = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final success = await authProvider.changeMasterPassword(
        _currentPinController.text,
        _newPin,
      );

      if (mounted) {
        if (success) {
          HapticFeedback.mediumImpact();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: const [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(child: Text('Passcode changed successfully!')),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.all(16),
            ),
          );
          Navigator.of(context).pop();
        } else {
          HapticFeedback.heavyImpact();
          setState(() {
            _isVerifying = false;
            _errorMessage = 'Failed to change passcode. Please try again.';
          });
        }
      }
    } catch (e, stackTrace) {
      if (mounted) {
        HapticFeedback.heavyImpact();
        setState(() {
          _isVerifying = false;
          _errorMessage = 'An error occurred. Please try again.';
        });
      }
    }
  }

  Future<void> _handleBackPress() async {
    if (_currentStep > 0 && !_isVerifying) {
      await _slideController.reverse();
      setState(() {
        _currentStep--;
        _errorMessage = null;
        if (_currentStep == 1) {
          _confirmPinController.clear();
        } else if (_currentStep == 0) {
          _newPinController.clear();
          _newPin = '';
        }
      });
      await _slideController.forward();
    } else if (!_isVerifying) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: _currentStep == 0 && !_isVerifying,
      onPopInvoked: (didPop) {
        if (!didPop) _handleBackPress();
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        body: SafeArea(
          child: Column(
            children: [
              // Custom AppBar
              SizedBox(
                height: 56,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          _currentStep > 0 ? Icons.arrow_back : Icons.close,
                          color: theme.colorScheme.onSurface,
                        ),
                        onPressed: _isVerifying ? null : _handleBackPress,
                      ),
                      Expanded(
                        child: Text(
                          'Change Passcode',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Progress Indicator
              Padding(
                padding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 16.0),
                child: _buildProgressIndicator(theme),
              ),

              // Main Content
              Expanded(
                child: SlideTransition(
                  position: _slideAnimation,
                  child: _isVerifying
                      ? _buildVerifyingState(theme)
                      : _buildPinEntryContent(theme),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator(ThemeData theme) {
    return Row(
      children: List.generate(3, (index) {
        final isActive = index == _currentStep;
        final isCompleted = index < _currentStep;

        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: isCompleted || isActive
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant.withOpacity(0.3),
                  ),
                ),
              ),
              if (index < 2) const SizedBox(width: 8),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildPinEntryContent(ThemeData theme) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        final iconSectionHeight = availableHeight * 0.28;
        final pinSectionHeight = 100.0;
        final spacing = 16.0;
        final keypadHeight = availableHeight - iconSectionHeight - pinSectionHeight - spacing * 2;

        return Column(
          children: [
            SizedBox(
              height: iconSectionHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildStepIcon(theme),
                  const SizedBox(height: 16),
                  Flexible(
                    child: Text(
                      _getStepTitle(),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    child: Text(
                      _getStepSubtitle(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: spacing),

            SizedBox(
              height: pinSectionHeight,
              child: _buildPinInput(theme),
            ),

            SizedBox(height: spacing),

            SizedBox(
              height: keypadHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: _buildKeypad(theme, keypadHeight),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStepIcon(ThemeData theme) {
    IconData icon;
    switch (_currentStep) {
      case 0:
        icon = Icons.lock_outline_rounded;
        break;
      case 1:
        icon = Icons.lock_reset_rounded;
        break;
      case 2:
        icon = Icons.verified_user_outlined;
        break;
      default:
        icon = Icons.lock_outline_rounded;
    }

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 500),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.8 + (value * 0.2),
          child: Opacity(
            opacity: value,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        );
      },
    );
  }

  String _getStepTitle() {
    switch (_currentStep) {
      case 0:
        return 'Enter Current Passcode';
      case 1:
        return 'Enter New Passcode';
      case 2:
        return 'Confirm New Passcode';
      default:
        return '';
    }
  }

  String _getStepSubtitle() {
    switch (_currentStep) {
      case 0:
        return 'Verify your identity to continue';
      case 1:
        return 'Choose a new 4-digit passcode';
      case 2:
        return 'Re-enter your new passcode';
      default:
        return '';
    }
  }

  Widget _buildPinInput(ThemeData theme) {
    final defaultPinTheme = PinTheme(
      width: 56,
      height: 60,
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

    TextEditingController controller;
    GlobalKey<ShakeWidgetState> shakeKey;
    ValueChanged<String>? onCompleted;

    switch (_currentStep) {
      case 0:
        controller = _currentPinController;
        shakeKey = _currentPinShakeKey;
        onCompleted = _handleCurrentPinSubmit;
        break;
      case 1:
        controller = _newPinController;
        shakeKey = _newPinShakeKey;
        onCompleted = _handleNewPinSubmit;
        break;
      case 2:
        controller = _confirmPinController;
        shakeKey = _confirmPinShakeKey;
        onCompleted = _handleConfirmPinSubmit;
        break;
      default:
        controller = _currentPinController;
        shakeKey = _currentPinShakeKey;
        onCompleted = null;
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ShakeWidget(
          key: shakeKey,
          child: Pinput(
            length: 4,
            controller: controller,
            readOnly: true,
            obscureText: true,
            defaultPinTheme: defaultPinTheme,
            focusedPinTheme: focusedPinTheme,
            errorPinTheme: _errorMessage != null ? errorPinTheme : focusedPinTheme,
            onCompleted: onCompleted,
          ),
        ),
        SizedBox(
          height: 28,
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          )
              : null,
        ),
      ],
    );
  }

  Widget _buildKeypad(ThemeData theme, double availableHeight) {
    final buttonSize = ((availableHeight - 48) / 4).clamp(60.0, 80.0);
    final spacing = ((availableHeight - (buttonSize * 4)) / 3).clamp(8.0, 16.0);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['1', '2', '3']
              .map((e) => _KeypadButton(
            label: e,
            onPressed: () => _onKeypadTap(e),
            size: buttonSize,
          ))
              .toList(),
        ),
        SizedBox(height: spacing),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['4', '5', '6']
              .map((e) => _KeypadButton(
            label: e,
            onPressed: () => _onKeypadTap(e),
            size: buttonSize,
          ))
              .toList(),
        ),
        SizedBox(height: spacing),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['7', '8', '9']
              .map((e) => _KeypadButton(
            label: e,
            onPressed: () => _onKeypadTap(e),
            size: buttonSize,
          ))
              .toList(),
        ),
        SizedBox(height: spacing),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            SizedBox(width: buttonSize, height: buttonSize),
            _KeypadButton(
              label: '0',
              onPressed: () => _onKeypadTap('0'),
              size: buttonSize,
            ),
            _KeypadButton(
              child: Icon(
                Icons.backspace_outlined,
                size: buttonSize * 0.35,
                color: theme.colorScheme.onSurface,
              ),
              onPressed: _onBackspace,
              size: buttonSize,
            ),
          ],
        ),
      ],
    );
  }

  void _onKeypadTap(String value) {
    if (_isVerifying) return;

    HapticFeedback.lightImpact();
    TextEditingController controller;

    switch (_currentStep) {
      case 0:
        controller = _currentPinController;
        break;
      case 1:
        controller = _newPinController;
        break;
      case 2:
        controller = _confirmPinController;
        break;
      default:
        return;
    }

    if (controller.text.length < 4) {
      setState(() {
        controller.text += value;
      });
    }
  }

  void _onBackspace() {
    if (_isVerifying) return;

    HapticFeedback.lightImpact();
    TextEditingController controller;

    switch (_currentStep) {
      case 0:
        controller = _currentPinController;
        break;
      case 1:
        controller = _newPinController;
        break;
      case 2:
        controller = _confirmPinController;
        break;
      default:
        return;
    }

    if (controller.text.isNotEmpty) {
      setState(() {
        controller.text = controller.text.substring(0, controller.text.length - 1);
      });
    }
  }

  Widget _buildVerifyingState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 500),
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, value, child) {
              return Transform.scale(
                scale: 0.8 + (value * 0.2),
                child: Opacity(
                  opacity: value,
                  child: child,
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            _currentStep == 0 ? 'Verifying...' : 'Updating passcode...',
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please wait a moment',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final String? label;
  final Widget? child;
  final VoidCallback? onPressed;
  final double size;

  const _KeypadButton({
    this.label,
    this.child,
    this.onPressed,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          splashColor: theme.colorScheme.primary.withOpacity(0.1),
          highlightColor: theme.colorScheme.primary.withOpacity(0.05),
          child: Center(
            child: child ??
                (label != null
                    ? Text(
                  label!,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
                )
                    : null),
          ),
        ),
      ),
    );
  }
}