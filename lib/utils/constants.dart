// lib/utils/constants.dart (New File)

class AppConstants {
  // SharedPreferences Keys
  static const String hasSeenOnboardingKey = 'hasSeenOnboarding';
  static const String hasPromptedForBiometricsKey = 'hasPromptedForBiometrics';
  static const String accountOrderKey = 'account_order';
  static const String failedAttemptsKey = 'failed_attempts';
  static const String lockoutTimeKey = 'lockout_time';
  static const String biometricsKey = 'isBiometricsEnabled';
  static const String autoLockTimeoutKey = 'auto_lock_timeout_seconds';
  static const String wipeOnFailureKey = 'wipe_on_failure_enabled';
  static const String themeModeKey = 'theme_mode';

  // Secure Storage Keys
  static const String accountsKey = 'totp_accounts';
  static const String saltKey = 'master_salt';
  static const String sessionKeyStorageKey = 'session_key';
  static const String accountsSignatureKey = 'totp_accounts_signature';
  static const String backupPasswordKey = 'backup_password';
}