// lib/screens/manual_entry_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:athenkey/models/otp_account.dart';
import 'package:athenkey/services/home_provider.dart';
import 'package:otp/otp.dart' as otp_lib;
import 'dart:async';

// Animated fade and slide widget for staggered entry animations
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

// Manual entry screen for adding OTP accounts without QR scanning
class ManualEntryScreen extends StatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _issuerController = TextEditingController();
  final _accountNameController = TextEditingController();
  final _secretController = TextEditingController();
  final _counterController = TextEditingController(text: '0');

  OtpType _selectedType = OtpType.totp;
  otp_lib.Algorithm _selectedAlgorithm = otp_lib.Algorithm.SHA1;
  int _selectedDigits = 6;
  int _selectedPeriod = 30;
  bool _isSaving = false;
  bool _isAdvancedExpanded = false;

  static const _kVerticalPadding = 16.0;
  static const _kItemSpacing = 12.0;
  static const _kHorizontalPadding = 24.0;
  static const _kAnimationDelayStep = Duration(milliseconds: 100);
  static const _kAdaptiveBreakpoint = 400.0;

  @override
  void dispose() {
    _issuerController.dispose();
    _accountNameController.dispose();
    _secretController.dispose();
    _counterController.dispose();
    super.dispose();
  }

  Future<void> _saveAccount() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final newAccount = OtpAccount(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        issuer: _issuerController.text.trim(),
        accountName: _accountNameController.text.trim(),
        secret: _secretController.text.trim().replaceAll(' ', '').toUpperCase(),
        digits: _selectedDigits,
        period: _selectedPeriod,
        algorithm: _selectedAlgorithm,
        type: _selectedType,
        counter: _selectedType == OtpType.hotp ? int.parse(_counterController.text) : 0,
        timeOffsetSeconds: 0,
      );

      await Provider.of<HomeProvider>(context, listen: false).addAccount(newAccount);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${newAccount.issuer} account added successfully!'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );

        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving account: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  InputDecoration _buildInputDecoration({
    String? labelText,
    String? hintText,
    required IconData prefixIcon,
  }) {
    final theme = Theme.of(context);
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: Icon(prefixIcon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16.0),
        borderSide: BorderSide(color: theme.colorScheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16.0),
        borderSide: BorderSide(color: theme.colorScheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16.0),
        borderSide: BorderSide(color: theme.colorScheme.primary, width: 2.0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(title: const Text('Add Account Manually')),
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
                      const SizedBox(height: _kVerticalPadding),
                      _buildAdvancedOptions(theme),
                      const SizedBox(height: _kVerticalPadding * 2),
                      _buildSaveButton(theme),
                      const SizedBox(height: _kVerticalPadding * 2),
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
              hintText: 'e.g., Google, GitHub',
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
              hintText: 'e.g., user@example.com',
              prefixIcon: Icons.person_outline_rounded,
            ),
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Please enter an account name' : null,
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: _kItemSpacing),
        AnimatedFadeSlide(
          delay: _kAnimationDelayStep * 3,
          child: TextFormField(
            controller: _secretController,
            decoration: _buildInputDecoration(
              labelText: 'Secret Key',
              hintText: 'Enter key',
              prefixIcon: Icons.key_rounded,
            ),
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Please enter the secret key' : null,
            textInputAction: TextInputAction.done,
          ),
        ),
      ],
    );
  }

  Widget _buildAdvancedOptions(ThemeData theme) {
    return AnimatedFadeSlide(
      delay: _kAnimationDelayStep * 4,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: const Text('Advanced Options'),
          leading: Icon(
            Icons.tune_rounded,
            color: _isAdvancedExpanded ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
          ),
          onExpansionChanged: (isExpanding) {
            HapticFeedback.lightImpact();
            setState(() => _isAdvancedExpanded = isExpanding);
          },
          childrenPadding: const EdgeInsets.only(
            top: _kItemSpacing,
            bottom: _kVerticalPadding,
            left: 4,
            right: 4,
          ),
          children: [
            _LabeledControl(
              label: 'Account Type',
              control: SizedBox(
                width: double.infinity,
                child: SegmentedButton<OtpType>(
                  onSelectionChanged: (selection) {
                    HapticFeedback.lightImpact();
                    setState(() => _selectedType = selection.first);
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
    return UltimateDropdown<otp_lib.Algorithm>(
      label: 'Algorithm',
      icon: Icons.shield_outlined,
      value: _selectedAlgorithm,
      onChanged: (value) => setState(() => _selectedAlgorithm = value),
      items: otp_lib.Algorithm.values
          .map((algo) => DropdownItemModel(
        value: algo,
        text: algo.name.toUpperCase(),
        icon: Icons.shield_outlined,
      ))
          .toList(),
    );
  }

  Widget _buildDigitsDropdown() {
    return UltimateDropdown<int>(
      label: 'Digits',
      icon: Icons.pin_outlined,
      value: _selectedDigits,
      onChanged: (value) => setState(() => _selectedDigits = value),
      items: [6, 7, 8]
          .map((d) => DropdownItemModel(
        value: d,
        text: d.toString(),
        icon: Icons.pin_outlined,
      ))
          .toList(),
    );
  }

  Widget _buildPeriodOrCounterSection() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: _selectedType == OtpType.totp
          ? UltimateDropdown<int>(
        key: const ValueKey('period'),
        label: 'Period',
        icon: Icons.schedule_rounded,
        value: _selectedPeriod,
        onChanged: (value) => setState(() => _selectedPeriod = value),
        items: [15, 30, 60]
            .map((p) => DropdownItemModel(
          value: p,
          text: '$p seconds',
          icon: Icons.schedule_rounded,
        ))
            .toList(),
      )
          : _LabeledControl(
        key: const ValueKey('counter'),
        label: 'Initial Counter',
        control: TextFormField(
          controller: _counterController,
          decoration: _buildInputDecoration(
            labelText: 'Initial Counter',
            prefixIcon: Icons.replay_rounded,
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (v) => (v?.isEmpty ?? true) ? 'Please enter a counter' : null,
        ),
      ),
    );
  }

  Widget _buildSaveButton(ThemeData theme) {
    return AnimatedFadeSlide(
      delay: _kAnimationDelayStep * 5,
      child: SizedBox(
        height: 52,
        child: FilledButton.icon(
          onPressed: _isSaving ? null : _saveAccount,
          icon: _isSaving
              ? SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              color: theme.colorScheme.onPrimary,
              strokeWidth: 3,
            ),
          )
              : const Icon(Icons.save_alt_rounded),
          label: Text(_isSaving ? 'Saving...' : 'Save Account'),
        ),
      ),
    );
  }
}

// Helper widget for labeled form controls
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
              color: theme.colorScheme.onSurfaceVariant,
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

// Custom styled dropdown component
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
  // ... (paste your full implementation)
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
    // Paste your full createOverlay implementation
  }

  @override
  Widget build(BuildContext context) {
    // Paste your full build implementation
    return Container();
  }
}