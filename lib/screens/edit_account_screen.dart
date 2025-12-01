// lib/screens/edit_account_screen.dart

import 'dart:async';
import 'package:athenkey/screens/pin_verification_screen.dart';
import 'package:athenkey/utils/app_theme.dart';
import 'package:athenkey/widgets/shake_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:athenkey/models/otp_account.dart';
import 'package:athenkey/services/home_provider.dart';
import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/services/settings_provider.dart';
import 'package:athenkey/utils/app_widgets.dart';
import 'package:local_auth/local_auth.dart';
import 'package:otp/otp.dart';

// Reusable animation widget
class AnimatedFadeSlide extends StatefulWidget {
  final Duration delay;
  final Widget child;
  const AnimatedFadeSlide({super.key, required this.delay, required this.child});
  @override
  State<AnimatedFadeSlide> createState() => _AnimatedFadeSlideState();
}

class _AnimatedFadeSlideState extends State<AnimatedFadeSlide> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    final curve = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(curve);
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(curve);
    Timer(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(position: _slideAnimation, child: widget.child),
    );
  }
}

class EditAccountScreen extends StatefulWidget {
  final OtpAccount account;
  const EditAccountScreen({super.key, required this.account});

  @override
  State<EditAccountScreen> createState() => _EditAccountScreenState();
}

class _EditAccountScreenState extends State<EditAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _issuerController;
  late TextEditingController _accountNameController;
  late TextEditingController _secretController;
  late TextEditingController _counterController;
  late TextEditingController _offsetController;

  late OtpType _selectedType;
  late Algorithm _selectedAlgorithm;
  late int _selectedDigits;
  late int _selectedPeriod;
  bool _isAdvancedExpanded = false;
  bool _isSecretUnlocked = false;
  bool _isSaving = false;
  bool _hasChanges = false;

  static const _kVerticalPadding = 16.0;
  static const _kItemSpacing = 12.0;
  static const _kHorizontalPadding = 24.0;
  static const _kAnimationDelayStep = Duration(milliseconds: 100);
  static const _kAdaptiveBreakpoint = 400.0;

  @override
  void initState() {
    super.initState();
    _issuerController = TextEditingController(text: widget.account.issuer);
    _accountNameController = TextEditingController(text: widget.account.accountName);
    _secretController = TextEditingController();
    _selectedType = widget.account.type;
    _selectedAlgorithm = widget.account.algorithm;
    _selectedDigits = widget.account.digits;
    _selectedPeriod = widget.account.period;
    _counterController = TextEditingController(text: widget.account.counter.toString());
    _offsetController = TextEditingController(text: widget.account.timeOffsetSeconds.toString());

    _issuerController.addListener(_checkForChanges);
    _accountNameController.addListener(_checkForChanges);
    _secretController.addListener(_checkForChanges);
    _counterController.addListener(_checkForChanges);
    _offsetController.addListener(_checkForChanges);
  }

  @override
  void dispose() {
    _issuerController.dispose();
    _accountNameController.dispose();
    _secretController.dispose();
    _counterController.dispose();
    _offsetController.dispose();
    super.dispose();
  }

  void _checkForChanges() {
    final bool hasChanges =
        _issuerController.text.trim() != widget.account.issuer ||
            _accountNameController.text.trim() != widget.account.accountName ||
            (_isSecretUnlocked && _secretController.text.trim() != widget.account.secret) ||
            _selectedType != widget.account.type ||
            _selectedAlgorithm != widget.account.algorithm ||
            _selectedDigits != widget.account.digits ||
            _selectedPeriod != widget.account.period ||
            (int.tryParse(_counterController.text) ?? widget.account.counter) != widget.account.counter ||
            (int.tryParse(_offsetController.text) ?? widget.account.timeOffsetSeconds) != widget.account.timeOffsetSeconds;

    if (_hasChanges != hasChanges) {
      setState(() {
        _hasChanges = hasChanges;
      });
    }
  }

  Future<void> _authenticateAndToggleSecret() async {
    if (_isSecretUnlocked) {
      setState(() {
        _isSecretUnlocked = false;
        _secretController.clear();
      });
      _checkForChanges();
      return;
    }

    final settingsProvider = context.read<SettingsProvider>();
    bool isAuthenticated = false;

    if (settingsProvider.isBiometricsEnabled) {
      final localAuth = LocalAuthentication();
      try {
        isAuthenticated = await localAuth.authenticate(
          localizedReason: 'Please authenticate to reveal and edit the secret key.',
          options: const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
        );
      } catch (e) {
        isAuthenticated = false;
      }
    }

    if (!isAuthenticated && mounted) {
      isAuthenticated = await AppWidgets.showPinVerification(
        context,
        title: 'Reveal Secret Key',
        subtitle: 'Enter your passcode to view the secret',
        icon: Icons.key_rounded,
      );
    }

    if (isAuthenticated && mounted) {
      setState(() {
        _isSecretUnlocked = true;
        _secretController.text = widget.account.secret;
      });
      _checkForChanges();
    }
  }

  Future<void> _saveChanges() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;
    if (!_hasChanges) return;

    setState(() => _isSaving = true);

    try {
      final updatedAccount = OtpAccount(
        id: widget.account.id,
        secret: _isSecretUnlocked ? _secretController.text.trim() : widget.account.secret,
        issuer: _issuerController.text.trim(),
        accountName: _accountNameController.text.trim(),
        digits: _selectedDigits,
        period: _selectedPeriod,
        algorithm: _selectedAlgorithm,
        type: _selectedType,
        counter: int.tryParse(_counterController.text) ?? widget.account.counter,
        timeOffsetSeconds: int.tryParse(_offsetController.text) ?? 0,
      );

      await Provider.of<HomeProvider>(context, listen: false).updateAccount(updatedAccount);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: '${updatedAccount.issuer} account updated'),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: 'Failed to update account: $e', isError: true),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteAccount() async {
    final bool? confirmed = await AppWidgets.showConfirmationDialog(
      context: context,
      title: 'Delete Account?',
      message: 'This will permanently delete the ${widget.account.issuer} (${widget.account.accountName}) account. This action cannot be undone.',
      confirmText: 'Delete',
      cancelText: 'Cancel',
      isDangerous: true,
      icon: Icons.warning_amber_rounded,
    );

    if (confirmed == true && mounted) {
      await Provider.of<HomeProvider>(context, listen: false).deleteAccount(widget.account.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: '${widget.account.issuer} account deleted'),
        );
        Navigator.of(context).pop();
      }
    }
  }

  InputDecoration _buildInputDecoration({String? labelText, String? hintText, IconData? prefixIcon}) {
    final theme = Theme.of(context);
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      // Enhanced label style with better contrast
      labelStyle: TextStyle(
        color: theme.colorScheme.onSurface.withOpacity(0.9),
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
      floatingLabelStyle: TextStyle(
        color: theme.colorScheme.primary,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
      prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: theme.colorScheme.onSurface) : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        borderSide: BorderSide(color: theme.colorScheme.outline, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        borderSide: BorderSide(color: theme.colorScheme.outline, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        borderSide: BorderSide(color: theme.colorScheme.primary, width: 2.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Header with back button
          SliverAppBar(
            pinned: true,
            floating: false,
            expandedHeight: 100,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).pop(),
              tooltip: 'Back',
            ),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(
                left: 56,
                bottom: 16,
              ),
              title: Text(
                'Edit Account',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              centerTitle: false,
            ),
          ),

          // Spacing after header
          const SliverToBoxAdapter(
            child: SizedBox(height: 8),
          ),

          SliverToBoxAdapter(
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 600),
                padding: const EdgeInsets.symmetric(horizontal: _kHorizontalPadding),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: _kVerticalPadding / 2),
                      _buildPrimaryInfoSection(),
                      const SizedBox(height: _kItemSpacing),
                      _buildSecuritySection(theme),
                      const SizedBox(height: _kVerticalPadding),
                      _buildAdvancedOptionsSection(theme),
                      const SizedBox(height: _kVerticalPadding * 2),
                      _buildActionButtons(theme),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryInfoSection() {
    return Column(
      children: [
        AnimatedFadeSlide(
          delay: _kAnimationDelayStep * 1,
          child: TextFormField(
            controller: _issuerController,
            decoration: _buildInputDecoration(
              labelText: 'Issuer',
              prefixIcon: Icons.business_rounded,
            ),
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Please enter an issuer' : null,
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: _kItemSpacing),
        AnimatedFadeSlide(
          delay: _kAnimationDelayStep * 2,
          child: TextFormField(
            controller: _accountNameController,
            decoration: _buildInputDecoration(
              labelText: 'Account Name',
              prefixIcon: Icons.person_outline_rounded,
            ),
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Please enter an account name' : null,
            textInputAction: TextInputAction.next,
          ),
        ),
      ],
    );
  }

  Widget _buildSecuritySection(ThemeData theme) {
    return AnimatedFadeSlide(
      delay: _kAnimationDelayStep * 3,
      child: _LabeledControl(
        label: 'Secret Key',
        control: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
          child: _isSecretUnlocked
              ? TextFormField(
            key: const ValueKey('secret_unlocked'),
            controller: _secretController,
            decoration: _buildInputDecoration(prefixIcon: Icons.lock_open_rounded).copyWith(
              hintText: 'Enter new secret key',
              suffixIcon: IconButton(
                icon: Icon(Icons.visibility_off_outlined, color: theme.colorScheme.onSurface),
                tooltip: 'Hide Secret',
                onPressed: _authenticateAndToggleSecret,
              ),
            ),
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Secret key cannot be empty' : null,
          )
              : GestureDetector(
            key: const ValueKey('secret_locked'),
            onTap: _authenticateAndToggleSecret,
            child: InputDecorator(
              decoration: _buildInputDecoration(prefixIcon: Icons.lock_outline_rounded).copyWith(
                fillColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                filled: true,
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: Icon(Icons.visibility_rounded, color: theme.colorScheme.primary),
                ),
              ),
              child: Text(
                '••••••••••••••••',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAdvancedOptionsSection(ThemeData theme) {
    return AnimatedFadeSlide(
      delay: _kAnimationDelayStep * 4,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          onExpansionChanged: (isExpanding) {
            HapticFeedback.lightImpact();
            setState(() => _isAdvancedExpanded = isExpanding);
          },
          title: Text(
            'Advanced Options',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          leading: Icon(
            Icons.tune_rounded,
            color: _isAdvancedExpanded ? theme.colorScheme.primary : theme.colorScheme.onSurface,
          ),
          childrenPadding: const EdgeInsets.only(top: _kItemSpacing, bottom: _kVerticalPadding, left: 4, right: 4),
          children: [
            _LabeledControl(
              label: 'Account Type',
              control: SizedBox(
                width: double.infinity,
                child: SegmentedButton<OtpType>(
                  onSelectionChanged: (selection) {
                    HapticFeedback.lightImpact();
                    setState(() {
                      _selectedType = selection.first;
                      _checkForChanges();
                    });
                  },
                  segments: const [
                    ButtonSegment(
                      value: OtpType.totp,
                      label: Text('Time'),
                      icon: Icon(Icons.timer_outlined, size: 20),
                    ),
                    ButtonSegment(
                      value: OtpType.hotp,
                      label: Text('Counter'),
                      icon: Icon(Icons.tag_rounded, size: 20),
                    ),
                  ],
                  selected: {_selectedType},
                ),
              ),
            ),
            const SizedBox(height: _kVerticalPadding),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < _kAdaptiveBreakpoint) {
                  return Column(
                    children: [
                      _buildAlgorithmDropdown(),
                      const SizedBox(height: _kVerticalPadding),
                      _buildDigitsDropdown(),
                    ],
                  );
                } else {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildAlgorithmDropdown()),
                      const SizedBox(width: _kItemSpacing),
                      Expanded(child: _buildDigitsDropdown()),
                    ],
                  );
                }
              },
            ),
            const SizedBox(height: _kVerticalPadding),
            _buildPeriodOrCounterSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildAlgorithmDropdown() {
    return UltimateDropdown<Algorithm>(
      label: 'Algorithm',
      icon: Icons.shield_outlined,
      value: _selectedAlgorithm,
      onChanged: (value) {
        setState(() {
          _selectedAlgorithm = value;
          _checkForChanges();
        });
      },
      items: Algorithm.values
          .map((algo) => DropdownItemModel(value: algo, text: algo.name, icon: Icons.shield_outlined))
          .toList(),
    );
  }

  Widget _buildDigitsDropdown() {
    return UltimateDropdown<int>(
      label: 'Digits',
      icon: Icons.pin_outlined,
      value: _selectedDigits,
      onChanged: (value) {
        setState(() {
          _selectedDigits = value;
          _checkForChanges();
        });
      },
      items: [6, 7, 8].map((d) => DropdownItemModel(value: d, text: d.toString(), icon: Icons.pin_outlined)).toList(),
    );
  }

  Widget _buildPeriodDropdown() {
    return UltimateDropdown<int>(
      label: 'Period',
      icon: Icons.schedule_rounded,
      value: _selectedPeriod,
      onChanged: (value) {
        setState(() {
          _selectedPeriod = value;
          _checkForChanges();
        });
      },
      items: [15, 30, 60]
          .map((p) => DropdownItemModel(value: p, text: '$p seconds', icon: Icons.schedule_rounded))
          .toList(),
    );
  }

  Widget _buildOffsetField() {
    return _LabeledControl(
      label: 'Time Offset',
      control: TextFormField(
        controller: _offsetController,
        decoration: _buildInputDecoration(
          hintText: 'e.g. -5 or 10',
          prefixIcon: Icons.timelapse_rounded,
        ),
        keyboardType: const TextInputType.numberWithOptions(signed: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^-?[0-9]*'))],
        validator: (v) {
          if (v == null || v.isEmpty || int.tryParse(v) == null) {
            return 'Please enter a valid number';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildPeriodOrCounterSection() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: animation, child: child),
        );
      },
      child: _selectedType == OtpType.totp
          ? LayoutBuilder(
        key: const ValueKey('totp_fields'),
        builder: (context, constraints) {
          if (constraints.maxWidth < _kAdaptiveBreakpoint) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildPeriodDropdown(),
                const SizedBox(height: _kVerticalPadding),
                _buildOffsetField(),
              ],
            );
          } else {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildPeriodDropdown()),
                const SizedBox(width: _kItemSpacing),
                Expanded(child: _buildOffsetField()),
              ],
            );
          }
        },
      )
          : _LabeledControl(
        key: const ValueKey('hotp_fields'),
        label: 'Counter',
        control: TextFormField(
          controller: _counterController,
          decoration: _buildInputDecoration(prefixIcon: Icons.replay_rounded),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (v) => (v == null || v.isEmpty) ? 'Please enter the counter' : null,
        ),
      ),
    );
  }

  Widget _buildActionButtons(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedFadeSlide(
          delay: _kAnimationDelayStep * 5,
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: (_hasChanges && !_isSaving) ? _saveChanges : null,
              icon: _isSaving
                  ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.onPrimary),
                ),
              )
                  : const Icon(Icons.save_alt_rounded),
              label: Text(
                _isSaving ? 'Saving...' : 'Save Changes',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _hasChanges
                    ? null
                    : theme.colorScheme.surfaceVariant,
                foregroundColor: _hasChanges
                    ? null
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(height: _kItemSpacing),
        AnimatedFadeSlide(
          delay: _kAnimationDelayStep * 6,
          child: SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                side: BorderSide(color: theme.colorScheme.error, width: 2.0),
              ),
              onPressed: _isSaving ? null : _deleteAccount,
              icon: const Icon(Icons.delete_forever_rounded),
              label: const Text(
                'Delete Account',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        const SizedBox(height: _kVerticalPadding * 2),
      ],
    );
  }
}

class _LabeledControl extends StatelessWidget {
  final String label;
  final Widget control;

  const _LabeledControl({
    Key? key,
    required this.label,
    required this.control,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12.0, bottom: 8.0),
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        control,
      ],
    );
  }
}

class DropdownItemModel<T> {
  final T value;
  final String text;
  final IconData icon;
  DropdownItemModel({required this.value, required this.text, required this.icon});
}

class UltimateDropdown<T> extends StatefulWidget {
  final String label;
  final IconData icon;
  final T value;
  final List<DropdownItemModel<T>> items;
  final ValueChanged<T> onChanged;

  const UltimateDropdown({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  State<UltimateDropdown<T>> createState() => _UltimateDropdownState<T>();
}

class _UltimateDropdownState<T> extends State<UltimateDropdown<T>> {
  final GlobalKey _anchorKey = GlobalKey();
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;

  @override
  void dispose() {
    _removeOverlay();
    super.dispose();
  }

  void _toggleDropdown() {
    if (_isOpen) {
      _removeOverlay();
    } else {
      _createOverlay();
    }
  }

  void _removeOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
      if (mounted) setState(() => _isOpen = false);
    }
  }

  void _createOverlay() {
    final renderBox = _anchorKey.currentContext!.findRenderObject() as RenderBox;
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(child: GestureDetector(onTap: _toggleDropdown)),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: const Offset(0, 8),
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                tween: Tween(begin: 0.0, end: 1.0),
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.scale(
                      scale: 0.95 + (value * 0.05),
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                  );
                },
                child: Material(
                  elevation: 4,
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMedium)),
                  child: Container(
                    width: size.width,
                    constraints: const BoxConstraints(maxHeight: 250),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(8.0),
                      shrinkWrap: true,
                      itemCount: widget.items.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 4),
                      itemBuilder: (context, index) {
                        final item = widget.items[index];
                        final isSelected = item.value == widget.value;
                        final theme = Theme.of(context);
                        final color = isSelected
                            ? theme.colorScheme.primary.withOpacity(0.12)
                            : Colors.transparent;
                        final textColor = isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface;

                        return Material(
                          color: color,
                          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                          child: InkWell(
                            onTap: () {
                              if (!isSelected) widget.onChanged(item.value);
                              _toggleDropdown();
                            },
                            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
                              child: Row(
                                children: [
                                  Icon(item.icon, size: 22, color: textColor),
                                  const SizedBox(width: 12),
                                  Text(
                                    item.text,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: textColor,
                                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedItem = widget.items.firstWhere((item) => item.value == widget.value);

    return _LabeledControl(
      label: widget.label,
      control: CompositedTransformTarget(
        link: _layerLink,
        child: GestureDetector(
          key: _anchorKey,
          onTap: _toggleDropdown,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
            decoration: BoxDecoration(
              border: Border.all(
                color: _isOpen ? theme.colorScheme.primary : theme.colorScheme.outline,
                width: _isOpen ? 2.5 : 1.5,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              color: theme.colorScheme.surface,
            ),
            child: Row(
              children: [
                Icon(widget.icon, color: theme.colorScheme.onSurface),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    selectedItem.text,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  _isOpen ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
                  color: theme.colorScheme.onSurface,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}