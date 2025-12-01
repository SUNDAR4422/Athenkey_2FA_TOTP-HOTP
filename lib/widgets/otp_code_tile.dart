// lib/widgets/otp_code_tile.dart

import 'dart:async';
import 'package:athenkey/models/otp_account.dart';
import 'package:athenkey/screens/edit_account_screen.dart';
import 'package:athenkey/services/home_provider.dart';
import 'package:athenkey/services/otp_service.dart';
import 'package:athenkey/services/settings_provider.dart';
import 'package:athenkey/utils/app_theme.dart';
import 'package:athenkey/utils/custom_page_route.dart';
import 'package:athenkey/widgets/issuer_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:otp/otp.dart';
import 'package:provider/provider.dart';

class OtpCodeTile extends StatefulWidget {
  final OtpAccount account;

  const OtpCodeTile({
    super.key,
    required this.account,
  });

  @override
  State<OtpCodeTile> createState() => _OtpCodeTileState();
}

class _OtpCodeTileState extends State<OtpCodeTile> with TickerProviderStateMixin {
  final OtpService _otpService = OtpService();
  bool _isIncrementing = false;
  bool _justCopied = false;

  // Track local visibility override state
  bool? _localVisibilityOverride;

  late AnimationController _scaleController;
  late AnimationController _successController;
  late AnimationController _borderAnimationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _borderAnimation;

  late int _currentCounter;
  late String _currentCode;

  // Optimized card height for better display
  static const double cardHeight = 150.0;

  @override
  void initState() {
    super.initState();

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );

    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    // Faster animation (450ms)
    _borderAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    // More pronounced animation curve
    _borderAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _borderAnimationController,
        curve: Curves.easeOutBack,
      ),
    );

    _currentCounter = widget.account.counter;
    _currentCode = _generateHotpCode(_currentCounter);
  }

  @override
  void didUpdateWidget(OtpCodeTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.account.counter != widget.account.counter) {
      _currentCounter = widget.account.counter;
      _currentCode = _generateHotpCode(_currentCounter);
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _successController.dispose();
    _borderAnimationController.dispose();
    super.dispose();
  }

  String _generateHotpCode(int counter) {
    try {
      return OTP.generateHOTPCodeString(
        widget.account.secret,
        counter,
        length: widget.account.digits,
        algorithm: widget.account.algorithm,
      );
    } catch (e) {
      return "Error";
    }
  }

  // Determine if code should be hidden based on settings and local override
  bool _shouldHideCode(bool globalSetting) {
    // Local override takes precedence if set
    return _localVisibilityOverride ?? globalSetting;
  }

  // Toggle visibility for this specific card
  void _toggleLocalVisibility() {
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    final globalHideSetting = settings.hideCodesEnabled;

    // Toggle based on current effective state
    final currentlyHidden = _shouldHideCode(globalHideSetting);

    setState(() {
      _localVisibilityOverride = !currentlyHidden;
    });

    // Provide haptic feedback
    HapticFeedback.lightImpact();
  }

  Future<void> _incrementHotp() async {
    if (_isIncrementing) return;

    HapticFeedback.heavyImpact();

    setState(() {
      _isIncrementing = true;
      _currentCounter++;
      _currentCode = _generateHotpCode(_currentCounter);
    });

    await Provider.of<HomeProvider>(context, listen: false)
        .incrementHotpCounter(widget.account.id);

    if (mounted) {
      setState(() => _isIncrementing = false);
    }
  }

  void _copyToClipboard(String code) {
    if (code == "Error" || _justCopied) return;

    // Copy to clipboard
    Clipboard.setData(ClipboardData(text: code));

    // Provide haptic feedback
    HapticFeedback.heavyImpact();

    // Update state for animation
    setState(() => _justCopied = true);

    // Animated border effect when copying
    _borderAnimationController.forward().then((_) {
      _borderAnimationController.reverse();
    });

    // Scale animation for visual feedback
    _scaleController.forward().then((_) => _scaleController.reverse());

    // Success animation
    _successController.forward(from: 0.0);

    // Reset state after animation completes
    Timer(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() => _justCopied = false);
        _successController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final homeProvider = Provider.of<HomeProvider>(context, listen: false);
    final settings = Provider.of<SettingsProvider>(context);
    final isSelected = homeProvider.selectedAccountIds.contains(widget.account.id);
    final isReorderMode = homeProvider.isReorderMode;

    final theme = Theme.of(context);

    String code;
    int remainingSeconds = 0;

    if (widget.account.type == OtpType.totp) {
      code = _otpService.generateTotpCode(
        secret: widget.account.secret,
        digits: widget.account.digits,
        period: widget.account.period,
        algorithm: widget.account.algorithm,
        timeOffsetSeconds: widget.account.timeOffsetSeconds,
      );
      remainingSeconds = _otpService.getRemainingSeconds(period: widget.account.period);
    } else {
      code = _currentCode;
    }

    // Check if code should be hidden using combined logic
    final isCodeHidden = _shouldHideCode(settings.hideCodesEnabled);

    // Format code based on visibility state
    String displayCode;
    if (isCodeHidden) {
      // Use asterisks (*) for hidden codes
      displayCode = '*' * (code.length);
      // Format with spaces if needed
      if (code.length >= 6) {
        final half = (code.length / 2).ceil();
        displayCode = '${displayCode.substring(0, half)} ${displayCode.substring(half)}';
      }
    } else {
      // Regular code formatting
      displayCode = code;
      if (code != "Error" && code.length >= 6) {
        final half = (code.length / 2).ceil();
        displayCode = '${code.substring(0, half)} ${code.substring(half)}';
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: GestureDetector(
          onTap: () {
            if (isReorderMode) {
              homeProvider.toggleAccountSelection(widget.account.id);
            } else {
              _copyToClipboard(code);
            }
          },
          onLongPress: () {
            if (!isReorderMode) {
              HapticFeedback.mediumImpact();
              homeProvider.enableReorderMode(widget.account.id);
            }
          },
          child: AnimatedBuilder(
            animation: _borderAnimation,
            builder: (context, child) {
              return Container(
                height: cardHeight,
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _borderAnimation.value > 0
                        ? theme.colorScheme.primary.withOpacity(_borderAnimation.value * 0.9)
                        : isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant.withOpacity(0.3),
                    width: _borderAnimation.value > 0
                        ? 2.0 + (_borderAnimation.value * 1.5)
                        : isSelected ? 2.0 : 1.0,
                  ),
                  boxShadow: [
                    if (_borderAnimation.value > 0)
                      BoxShadow(
                        // Primary outer shadow
                        color: theme.colorScheme.primary.withOpacity(0.3 * _borderAnimation.value),
                        blurRadius: 16 + (_borderAnimation.value * 8),
                        spreadRadius: _borderAnimation.value * 2,
                        offset: const Offset(0, 4),
                      ),
                    if (_borderAnimation.value > 0)
                      BoxShadow(
                        // Secondary inner glow
                        color: theme.colorScheme.primary.withOpacity(0.2 * _borderAnimation.value),
                        blurRadius: 4,
                        spreadRadius: _borderAnimation.value * 1,
                        offset: const Offset(0, 0),
                      ),
                    if (_borderAnimation.value <= 0)
                      BoxShadow(
                        color: theme.colorScheme.shadow.withOpacity(0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: widget.account.type == OtpType.totp
                      ? _buildTotpCard(theme, isReorderMode, isSelected, remainingSeconds, displayCode, code, isCodeHidden)
                      : _buildHotpCard(theme, isReorderMode, isSelected, displayCode, code, isCodeHidden),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTotpCard(
      ThemeData theme,
      bool isReorderMode,
      bool isSelected,
      int remainingSeconds,
      String displayCode,
      String code,
      bool isCodeHidden,
      ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeader(theme, isReorderMode, isSelected, remainingSeconds, isTotp: true, isCodeHidden: isCodeHidden),

        // Main content area with code display
        Expanded(
          child: _buildCodeArea(theme, displayCode, code, isCodeHidden),
        ),

        // Bottom progress indicator
        SizedBox(
          height: 3,
          child: LinearProgressIndicator(
            value: remainingSeconds / widget.account.period,
            backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation(_getTimerColor(remainingSeconds)),
          ),
        ),
      ],
    );
  }

  Widget _buildHotpCard(
      ThemeData theme,
      bool isReorderMode,
      bool isSelected,
      String displayCode,
      String code,
      bool isCodeHidden,
      ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildHeader(theme, isReorderMode, isSelected, 0, isTotp: false, isCodeHidden: isCodeHidden),

        // Main content area with code display
        Expanded(
          child: _buildCodeArea(theme, displayCode, code, isCodeHidden),
        ),

        _buildCounterFooter(theme),
      ],
    );
  }

  // Header section with proper button alignment
  Widget _buildHeader(
      ThemeData theme,
      bool isReorderMode,
      bool isSelected,
      int remainingSeconds, {
        required bool isTotp,
        required bool isCodeHidden,
      }) {
    return Stack(
      children: [
        // Base header layout with padding
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
          child: Row(
            children: [
              // Circular icon with logo or first letter
              SizedBox(
                width: 36,
                height: 36,
                child: IssuerIcon(
                  issuer: widget.account.issuer,
                  size: 36,
                ),
              ),
              const SizedBox(width: 8),

              // Issuer & Account
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.account.issuer,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        height: 1.0,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.account.accountName.isNotEmpty)
                      Text(
                        widget.account.accountName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
                          fontSize: 15,
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),

              if (!isReorderMode) ...[
                // Timer/generator button
                if (isTotp)
                  _buildCompactTimer(theme, remainingSeconds)
                else
                  _buildCompactRefresh(theme),

                const SizedBox(width: 8),

                // Edit button
                _buildEditButton(theme),
              ] else
                Icon(
                  isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  size: 22,
                ),
            ],
          ),
        ),
      ],
    );
  }

  // Code display area with visibility toggle button aligned to edit button
  Widget _buildCodeArea(ThemeData theme, String displayCode, String code, bool isCodeHidden) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            // Center the code
            Positioned.fill(
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.9, end: 1.0).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: _justCopied
                      ? _buildCopiedIndicator(theme)
                      : Padding(
                    // Add padding to shift code slightly left to balance with eye button
                    padding: const EdgeInsets.only(right: 20),
                    child: Text(
                      displayCode,
                      key: ValueKey(displayCode),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.robotoMono(
                        fontSize: 34,
                        fontWeight: FontWeight.w600,
                        color: isCodeHidden
                            ? theme.colorScheme.onSurfaceVariant.withOpacity(0.6)
                            : theme.colorScheme.onSurface,
                        letterSpacing: isCodeHidden ? 2.0 : 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Position visibility toggle precisely under the edit button
            Positioned(
              top: 8,  // Align with middle of code vertically
              right: 8, // Same padding as edit button
              child: _buildVisibilityToggle(theme, isCodeHidden),
            ),
          ],
        );
      },
    );
  }

  Widget _buildVisibilityToggle(ThemeData theme, bool isCodeHidden) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _toggleLocalVisibility,
          child: Center(
            child: Icon(
              isCodeHidden ? Icons.visibility_off : Icons.visibility,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEditButton(ThemeData theme) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.of(context).push(
              FadePageRoute(
                child: EditAccountScreen(account: widget.account),
              ),
            );
          },
          child: Center(
            child: Icon(
              Icons.edit_rounded,
              size: 18,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCounterFooter(ThemeData theme) {
    String formattedCounter = _currentCounter.toString();
    if (_currentCounter >= 1000) {
      formattedCounter = _currentCounter.toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (Match m) => '${m[1]},',
      );
    }

    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.tag_rounded,
            size: 10,
            color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              'Count: $formattedCounter',
              style: GoogleFonts.robotoMono(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
                height: 1.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactTimer(ThemeData theme, int seconds) {
    final Color timeColor = _getTimerColor(seconds);

    return Container(
      width: 54,
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: timeColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: timeColor.withOpacity(0.3),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 13,
            color: timeColor,
          ),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              '$seconds',
              style: GoogleFonts.robotoMono(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: timeColor,
                height: 1.0,
              ),
              overflow: TextOverflow.clip,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactRefresh(ThemeData theme) {
    return Container(
      width: 54,
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _isIncrementing ? null : _incrementHotp,
          child: Center(
            child: _isIncrementing
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(Colors.white),
              ),
            )
                : const Icon(
              Icons.refresh_rounded,
              size: 20,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Color _getTimerColor(int seconds) {
    if (seconds <= 5) return const Color(0xFFE53935);
    if (seconds <= 10) return const Color(0xFFFB8C00);
    return const Color(0xFF1976D2);
  }

  Widget _buildCopiedIndicator(ThemeData theme) {
    return FadeTransition(
      opacity: _successController,
      child: Row(
        key: const ValueKey('copied'),
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: theme.colorScheme.primary,
            size: 22,
          ),
          const SizedBox(width: 8),
          Text(
            'COPIED!',
            style: GoogleFonts.robotoMono(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
              letterSpacing: 1.5,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}