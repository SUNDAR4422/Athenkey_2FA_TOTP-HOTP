// lib/widgets/error_switch.dart

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// A custom switch widget that uses error colors when active
class ErrorSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const ErrorSwitch({
    super.key,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Use platform-specific switch
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return CupertinoSwitch(
        value: value,
        onChanged: onChanged,
        activeColor: theme.colorScheme.error,
      );
    }

    return Switch(
      value: value,
      onChanged: onChanged,
      activeColor: Colors.white,
      activeTrackColor: theme.colorScheme.error,
      inactiveThumbColor: theme.colorScheme.outline,
      inactiveTrackColor: theme.colorScheme.surfaceVariant,
    );
  }
}