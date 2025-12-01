// lib/screens/settings_screen.dart

import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:athenkey/screens/change_password_screen.dart';
import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/services/home_provider.dart';
import 'package:athenkey/services/secure_storage_service.dart';
import 'package:athenkey/services/settings_provider.dart';
import 'package:athenkey/utils/app_theme.dart';
import 'package:athenkey/utils/app_widgets.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../widgets/error_switch.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _localAuth = LocalAuthentication();

  Future<void> _handleBiometricToggle(bool enable) async {
    final settings = context.read<SettingsProvider>();

    if (!enable) {
      await settings.setBiometricsEnabled(false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: 'Biometrics disabled'),
        );
      }
      return;
    }

    try {
      final bool didAuth = await _localAuth.authenticate(
        localizedReason: 'Please authenticate to enable biometric unlock',
        options: const AuthenticationOptions(biometricOnly: true),
      );

      if (didAuth) {
        await settings.setBiometricsEnabled(true);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            AppWidgets.snackBar(message: 'Biometrics enabled successfully!'),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            AppWidgets.snackBar(message: 'Biometric authentication failed', isError: true),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: 'Could not enable biometrics', isError: true),
        );
      }
    }
  }

  // Handle hide codes toggle with haptic feedback
  Future<void> _handleHideCodesToggle(bool enable) async {
    final settings = context.read<SettingsProvider>();

    // Add haptic feedback
    HapticFeedback.mediumImpact();

    await settings.setHideCodesEnabled(enable);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppWidgets.snackBar(
          message: enable
          // Updated message to mention asterisks instead of dots
              ? '🔒 Codes will be masked with asterisks (******)'
              : '👁️ Codes will be visible on home screen',
        ),
      );
    }
  }

  Future<void> _exportAccounts() async {
    final service = SecureStorageService.instance;
    final authProvider = context.read<AuthProvider>();

    final backupPassword = await _showSetBackupPasswordDialog();
    if (backupPassword == null || backupPassword.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: 'Export cancelled'),
        );
      }
      return;
    }

    if (mounted) AppWidgets.showLoadingDialog(context, message: 'Exporting accounts...');

    try {
      authProvider.setExternalActionInProgress(true);
      final encrypted = await service.exportEncryptedData(backupPassword);
      final bytes = Uint8List.fromList(utf8.encode(encrypted));

      if (mounted) AppWidgets.hideLoadingDialog(context);

      final fileName = 'athenkey_backup_${DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now())}.athenkey';
      await FilePicker.platform.saveFile(
        dialogTitle: 'Save Backup',
        fileName: fileName,
        bytes: bytes,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: 'Accounts exported successfully!'),
        );
      }
    } catch (e) {
      if (mounted) {
        AppWidgets.hideLoadingDialog(context);
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: 'Export failed: $e', isError: true),
        );
      }
    } finally {
      authProvider.setExternalActionInProgress(false);
    }
  }

  Future<void> _importAccounts() async {
    final service = SecureStorageService.instance;
    final authProvider = context.read<AuthProvider>();

    try {
      authProvider.setExternalActionInProgress(true);
      final result = await FilePicker.platform.pickFiles(type: FileType.any);
      if (result == null || result.files.single.path == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            AppWidgets.snackBar(message: 'Import cancelled'),
          );
        }
        return;
      }

      final file = File(result.files.single.path!);
      final backupJson = await file.readAsString();
      if (!mounted) return;

      final password = await _showImportPasswordDialog();
      if (password == null || password.isEmpty) return;

      if (mounted) AppWidgets.showLoadingDialog(context, message: 'Importing accounts...');

      final count = await service.importEncryptedData(backupJson, password);

      if (mounted) {
        AppWidgets.hideLoadingDialog(context);
        await context.read<HomeProvider>().loadAccounts();
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: 'Imported $count accounts successfully!'),
        );
      }
    } catch (e) {
      if (mounted) {
        AppWidgets.hideLoadingDialog(context);
        ScaffoldMessenger.of(context).showSnackBar(
          AppWidgets.snackBar(message: 'Import failed: $e', isError: true),
        );
      }
    } finally {
      authProvider.setExternalActionInProgress(false);
    }
  }

  Future<String?> _showSetBackupPasswordDialog() async {
    final formKey = GlobalKey<FormState>();
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool obscurePass = true;
    bool obscureConfirm = true;

    return showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Create Export Password'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Enter a strong password for this export. This password will not be saved.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppTheme.spaceLarge),
                  TextFormField(
                    controller: passCtrl,
                    obscureText: obscurePass,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(obscurePass ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => obscurePass = !obscurePass),
                      ),
                    ),
                    validator: (v) => (v?.length ?? 0) < 8 ? 'At least 8 characters' : null,
                  ),
                  const SizedBox(height: AppTheme.spaceMedium),
                  TextFormField(
                    controller: confirmCtrl,
                    obscureText: obscureConfirm,
                    decoration: InputDecoration(
                      labelText: 'Confirm Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(obscureConfirm ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => obscureConfirm = !obscureConfirm),
                      ),
                    ),
                    validator: (v) => v != passCtrl.text ? 'Passwords do not match' : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context, passCtrl.text);
                }
              },
              child: const Text('Export'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _showImportPasswordDialog() async {
    final ctrl = TextEditingController();
    bool obscureText = true;

    return showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Enter Backup Password'),
          content: TextField(
            controller: ctrl,
            obscureText: obscureText,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(obscureText ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => obscureText = !obscureText),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, ctrl.text),
              child: const Text('Restore'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmWipeSettingChange(bool newValue) async {
    final settings = context.read<SettingsProvider>();
    if (newValue) {
      final confirm = await AppWidgets.showConfirmationDialog(
        context: context,
        title: 'ARE YOU SURE?',
        message: 'If enabled, ALL accounts will be permanently deleted after 15 failed login attempts.\n\nMake sure you have a secure backup!',
        confirmText: 'Enable',
        cancelText: 'Cancel',
        isDangerous: true,
        icon: Icons.warning_amber_rounded,
      );
      if (confirm) await settings.setWipeEnabled(true);
    } else {
      await settings.setWipeEnabled(false);
    }
  }

  Future<void> _showThemeSelectionDialog() async {
    final settings = context.read<SettingsProvider>();
    final options = {
      'Light': ThemeMode.light,
      'Dark': ThemeMode.dark,
      'System Default': ThemeMode.system,
    };

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.entries
              .map((e) => RadioListTile<ThemeMode>(
            title: Text(e.key),
            value: e.value,
            groupValue: settings.themeMode,
            onChanged: (v) {
              if (v != null) settings.setThemeMode(v);
              Navigator.pop(context);
            },
          ))
              .toList(),
        ),
      ),
    );
  }

  Future<void> _showTimeoutSelectionDialog() async {
    final settings = context.read<SettingsProvider>();
    final options = {
      '1 Minute': const Duration(minutes: 1),
      '5 Minutes': const Duration(minutes: 5),
      '15 Minutes': const Duration(minutes: 15),
      'Never': Duration.zero,
    };

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Auto-Lock Timeout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.entries
              .map((e) => RadioListTile<Duration>(
            title: Text(e.key),
            value: e.value,
            groupValue: settings.autoLockTimeout,
            onChanged: (v) {
              if (v != null) settings.setAutoLockTimeout(v);
              Navigator.pop(context);
            },
          ))
              .toList(),
        ),
      ),
    );
  }

  String _getThemeModeText(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System Default';
    }
  }

  String _getTimeoutText(Duration timeout) {
    if (timeout == Duration.zero) return 'Never';
    return '${timeout.inMinutes} Minute(s)';
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Header
          SliverAppBar(
            pinned: true,
            floating: false,
            expandedHeight: 80,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceMedium,
                vertical: AppTheme.spaceSmall,
              ),
              title: Text(
                'Settings',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              centerTitle: false,
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(AppTheme.spaceMedium),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Appearance Section
                AppWidgets.sectionHeader(
                  context: context,
                  title: 'Appearance',
                  icon: Icons.palette_outlined,
                ),
                AppWidgets.settingTile(
                  context: context,
                  leadingIcon: Icons.brightness_6_outlined,
                  title: 'App Theme',
                  subtitle: _getThemeModeText(settings.themeMode),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showThemeSelectionDialog,
                ),

                // Security Section
                AppWidgets.sectionHeader(
                  context: context,
                  title: 'Security',
                  icon: Icons.security_outlined,
                ),
                AppWidgets.settingTile(
                  context: context,
                  leadingIcon: Icons.fingerprint,
                  title: 'Biometric Unlock',
                  subtitle: 'Use Face ID or fingerprint',
                  trailing: Switch.adaptive(
                    value: settings.isBiometricsEnabled,
                    onChanged: _handleBiometricToggle,
                  ),
                ),

                // Hide Codes Setting - Updated subtitle to mention "asterisks" instead of "dots"
                AppWidgets.settingTile(
                  context: context,
                  leadingIcon: Icons.visibility_off_outlined,
                  title: 'Hide Codes',
                  subtitle: 'Mask OTP codes with asterisks for privacy',
                  trailing: Switch.adaptive(
                    value: settings.hideCodesEnabled,
                    onChanged: _handleHideCodesToggle,
                  ),
                ),

                AppWidgets.settingTile(
                  context: context,
                  leadingIcon: Icons.timer_outlined,
                  title: 'Auto-Lock Timeout',
                  subtitle: _getTimeoutText(settings.autoLockTimeout),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showTimeoutSelectionDialog,
                ),
                AppWidgets.settingTile(
                  context: context,
                  leadingIcon: Icons.lock_reset,
                  title: 'Change Passcode',
                  subtitle: 'Update your master passcode',
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
                  ),
                ),

                // Data Management Section
                AppWidgets.sectionHeader(
                  context: context,
                  title: 'Data Management',
                  icon: Icons.folder_outlined,
                ),
                AppWidgets.settingTile(
                  context: context,
                  leadingIcon: Icons.file_upload_outlined,
                  title: 'Export Accounts',
                  subtitle: 'Save encrypted backup file',
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _exportAccounts,
                ),
                AppWidgets.settingTile(
                  context: context,
                  leadingIcon: Icons.file_download_outlined,
                  title: 'Import Accounts',
                  subtitle: 'Restore from backup file',
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _importAccounts,
                ),

                // Danger Zone
                AppWidgets.sectionHeader(
                  context: context,
                  title: 'Danger Zone',
                  icon: Icons.warning_amber_rounded,
                  iconColor: theme.colorScheme.error,
                ),
                AppWidgets.settingTile(
                  context: context,
                  leadingIcon: Icons.delete_forever_outlined,
                  title: 'Wipe Data on Failure',
                  titleColor: theme.colorScheme.error,
                  subtitle: 'Deletes all data after 15 failed logins',
                  trailing: ErrorSwitch(
                    value: settings.isWipeEnabled,
                    onChanged: _confirmWipeSettingChange,
                  ),
                ),

                const SizedBox(height: AppTheme.spaceXLarge * 2),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}