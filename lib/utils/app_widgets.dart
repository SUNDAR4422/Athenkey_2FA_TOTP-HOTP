// lib/utils/app_widgets.dart

import 'package:flutter/material.dart';
import 'package:athenkey/utils/app_theme.dart';

import '../screens/pin_verification_screen.dart';

class AppWidgets {
  // ========== SNACKBAR ==========

  static Future<bool> showPinVerification(
      BuildContext context, {
        String title = 'Verify Your Identity',
        String subtitle = 'Enter your passcode to continue',
        IconData icon = Icons.shield_outlined,
      }) async {
    final result = await Navigator.of(context).push<bool>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => PinVerificationScreen(
          title: title,
          subtitle: subtitle,
          icon: icon,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Smooth fade transition
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 250),
        reverseTransitionDuration: const Duration(milliseconds: 200),
      ),
    );
    return result ?? false;
  }

  static SnackBar snackBar({
    required String message,
    bool isError = false,
    Duration duration = const Duration(seconds: 3),
    IconData? icon,
  }) {
    return SnackBar(
      content: Row(
        children: [
          Icon(
            icon ?? (isError ? Icons.error_outline : Icons.check_circle_outline),
            color: Colors.white,
            size: AppTheme.iconSmall,
          ),
          const SizedBox(width: AppTheme.spaceMedium),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
      backgroundColor: isError ? const Color(0xFFD32F2F) : const Color(0xFF2E7D32),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMedium)),
      margin: const EdgeInsets.all(AppTheme.spaceMedium),
      duration: duration,
      elevation: AppTheme.elevationMedium,
    );
  }

  // ========== LOADING DIALOG ==========

  static void showLoadingDialog(BuildContext context, {String message = 'Please wait...'}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXLarge)),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spaceLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: AppTheme.spaceLarge),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void hideLoadingDialog(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  // ========== CONFIRMATION DIALOG ==========

  static Future<bool> showConfirmationDialog({
    required BuildContext context,
    required String title,
    required String message,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDangerous = false,
    IconData? icon,
  }) async {
    final theme = Theme.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXLarge)),
        icon: icon != null
            ? Icon(
          icon,
          color: isDangerous ? theme.colorScheme.error : theme.colorScheme.primary,
          size: AppTheme.iconXLarge,
        )
            : null,
        title: Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            color: isDangerous ? theme.colorScheme.error : null,
          ),
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelText),
          ),
          FilledButton(
            style: isDangerous
                ? FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // ========== INFO DIALOG ==========

  static Future<void> showInfoDialog({
    required BuildContext context,
    required String title,
    required String message,
    String buttonText = 'OK',
    IconData? icon,
  }) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXLarge)),
        icon: icon != null
            ? Icon(icon, color: Theme.of(context).colorScheme.primary, size: AppTheme.iconXLarge)
            : null,
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(buttonText),
          ),
        ],
      ),
    );
  }

  // ========== SECTION HEADER ==========

  static Widget sectionHeader({
    required BuildContext context,
    required String title,
    required IconData icon,
    Color? iconColor,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        left: AppTheme.spaceSmall,
        bottom: AppTheme.spaceMedium,
        top: AppTheme.spaceLarge,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: AppTheme.iconSmall,
            color: iconColor ?? theme.colorScheme.primary,
          ),
          const SizedBox(width: AppTheme.spaceSmall),
          Text(
            title.toUpperCase(),
            style: theme.textTheme.labelLarge?.copyWith(
              color: iconColor ?? theme.colorScheme.primary,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  // ========== EMPTY STATE ==========

  static Widget emptyState({
    required String message,
    IconData icon = Icons.inbox_outlined,
    String? actionText,
    VoidCallback? onActionPressed,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: AppTheme.spaceMedium),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
          ),
          if (actionText != null && onActionPressed != null) ...[
            const SizedBox(height: AppTheme.spaceLarge),
            ElevatedButton.icon(
              onPressed: onActionPressed,
              icon: const Icon(Icons.add),
              label: Text(actionText),
            ),
          ],
        ],
      ),
    );
  }

  // ========== SETTING TILE ==========

  static Widget settingTile({
    required BuildContext context,
    required IconData leadingIcon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? titleColor,
  }) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spaceMedium),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceMedium),
          child: Row(
            children: [
              Icon(leadingIcon, color: theme.colorScheme.primary),
              const SizedBox(width: AppTheme.spaceMedium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(color: titleColor),
                    ),
                    const SizedBox(height: AppTheme.spaceXSmall),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppTheme.spaceSmall),
                trailing,
              ],
            ],
          ),
        ),
      ),
    );
  }
}