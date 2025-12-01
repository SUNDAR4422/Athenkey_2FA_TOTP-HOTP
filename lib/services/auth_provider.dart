import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:athenkey/services/secure_storage_service.dart';
import 'package:flutter_jailbreak_detection/flutter_jailbreak_detection.dart';

class AuthResult {
  final bool success;
  final String? message;
  final DateTime? lockoutUntil;
  AuthResult({this.success = false, this.message, this.lockoutUntil});
}

class AuthProvider with ChangeNotifier {
  final SecureStorageService _storageService = SecureStorageService.instance;

  bool _isUnlocked = false;

  bool get isUnlocked => _isUnlocked;

  bool _isPerformingExternalAction = false;

  bool get isPerformingExternalAction => _isPerformingExternalAction;

  int _failedAttempts = 0;
  DateTime? _lockoutEndTime;
  static const String _failedAttemptsKey = 'failed_attempts';
  static const String _lockoutTimeKey = 'lockout_time';

  bool _isDeviceCompromised = false;

  bool get isDeviceCompromised => _isDeviceCompromised;

  AuthProvider() {
    _loadFailureState();
    checkDeviceSecurity();
  }

  // --- Methods for loading state, checking security, etc. (Unchanged) ---
  Future<void> checkDeviceSecurity() async {
    bool isCompromised;
    try {
      isCompromised = await FlutterJailbreakDetection.jailbroken;
    }
    catch (e) {
      // Failed to check device security status - assume not compromised
      isCompromised = false;
    }
    if (_isDeviceCompromised != isCompromised) {
      _isDeviceCompromised = isCompromised;
      notifyListeners();
    }
  }

  Future<void> _loadFailureState() async {
    final prefs = await SharedPreferences.getInstance();
    _failedAttempts = prefs.getInt(_failedAttemptsKey) ?? 0;
    final lockoutMillis = prefs.getInt(_lockoutTimeKey);
    if (lockoutMillis != null) {
      _lockoutEndTime = DateTime.fromMillisecondsSinceEpoch(lockoutMillis);
    }
  }

  Future<void> _saveFailureState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_failedAttemptsKey, _failedAttempts);
    if (_lockoutEndTime != null) {
      await prefs.setInt(_lockoutTimeKey, _lockoutEndTime!.millisecondsSinceEpoch);
    } else {
      await prefs.remove(_lockoutTimeKey);
    }
  }

  void setExternalActionInProgress(bool inProgress) {
    _isPerformingExternalAction = inProgress;
  }

  Future<bool> isAppConfigured() => _storageService.isAppConfigured();

  Future<void> _wipeData() async {
    await _storageService.wipeAllData();
    _failedAttempts = 0;
    _lockoutEndTime = null;
    await _saveFailureState();
  }

  // --- Core App Lifecycle Methods (Setup, Lock, Unlock) ---

  Future<bool> setupMasterPassword(String password) async {
    try {
      await _storageService.setupMasterPassword(password);
      _isUnlocked = true;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> unlockWithBiometrics() async {
    final success = await _storageService.unlockWithBiometrics();
    if (success) {
      _isUnlocked = true;
      notifyListeners();
    }
    return success;
  }

  // Locks the app and clears the session
  Future<void> lockApp() async {
    await _storageService.lockApp();
    _isUnlocked = false;
    notifyListeners();
  }

  // --- RE-ARCHITECTED AUTHENTICATION LOGIC ---

  /// **Private core method for all password checks.**
  /// This is now the single source of truth for verification and failure handling.
  /// It NEVER touches the global `_isUnlocked` state.
  Future<AuthResult> _performPasswordCheck(String password) async {
    if (_lockoutEndTime != null && DateTime.now().isBefore(_lockoutEndTime!)) {
      return AuthResult(message: 'Too many failed attempts.', lockoutUntil: _lockoutEndTime);
    }

    final success = await _storageService.unlockApp(password);

    if (success) {
      _failedAttempts = 0;
      _lockoutEndTime = null;
      await _saveFailureState();
      return AuthResult(success: true);
    } else {
      _failedAttempts++;
      final prefs = await SharedPreferences.getInstance();
      final bool isWipeEnabled = prefs.getBool('wipe_on_failure_enabled') ?? false;
      const int wipeThreshold = 15;

      if (isWipeEnabled && _failedAttempts >= wipeThreshold) {
        await _wipeData();
        return AuthResult(message: 'Security Alert: All data has been wiped.');
      }

      Duration? lockoutDuration;
      if (_failedAttempts > 10)
        lockoutDuration = const Duration(minutes: 15);
      else if (_failedAttempts > 7)
        lockoutDuration = const Duration(minutes: 5);
      else if (_failedAttempts > 5)
        lockoutDuration = const Duration(minutes: 1);
      else if (_failedAttempts > 3) lockoutDuration = const Duration(seconds: 15);

      if (lockoutDuration != null) {
        _lockoutEndTime = DateTime.now().add(lockoutDuration);
        await _saveFailureState();
        return AuthResult(message: 'Too many failed attempts.', lockoutUntil: _lockoutEndTime);
      } else {
        await _saveFailureState();
        return AuthResult(message: 'Incorrect password.');
      }
    }
  }

  /// Unlocks the entire app. Uses the core check and then updates global state.
  Future<AuthResult> unlockApp(String password) async {
    final result = await _performPasswordCheck(password);
    if (result.success) {
      _isUnlocked = true;
      notifyListeners();
    }
    return result;
  }

  /// Verifies a password for a one-off action. Uses the core check but does NOT update global state.
  // In auth_provider.dart - REPLACE the verifyPassword method

  /// Verifies a password for a one-off action WITHOUT changing the unlock state.
  /// This ALWAYS verifies against the stored credentials, even if app is already unlocked.
  Future<AuthResult> verifyPassword(String password) async {
    // Check for lockout first
    if (_lockoutEndTime != null && DateTime.now().isBefore(_lockoutEndTime!)) {
      return AuthResult(message: 'Too many failed attempts.', lockoutUntil: _lockoutEndTime);
    }

    // Get the salt from storage
    final saltBase64 = await _storageService.getSalt();
    if (saltBase64 == null) {
      return AuthResult(message: 'App not configured', success: false);
    }

    // Derive the key from the provided password
    final prefs = await SharedPreferences.getInstance();
    final int iterations = prefs.getInt('pbkdf2_iterations') ?? 25000;

    final salt = base64.decode(saltBase64);
    final derivedKey = await _storageService.deriveKeyFromPassword(password, salt, iterations);

    // Get the stored session key (the correct key)
    final storedKeyBase64 = await _storageService.getStoredSessionKey();
    if (storedKeyBase64 == null) {
      return AuthResult(message: 'Session key not found', success: false);
    }

    // Compare the derived key with the stored key
    final isCorrect = base64.encode(derivedKey.bytes) == storedKeyBase64;

    if (isCorrect) {
      // Reset failure tracking on success
      _failedAttempts = 0;
      _lockoutEndTime = null;
      await _saveFailureState();
      return AuthResult(success: true);
    } else {
      // Handle failed verification
      _failedAttempts++;
      final bool isWipeEnabled = prefs.getBool('wipe_on_failure_enabled') ?? false;
      const int wipeThreshold = 15;

      if (isWipeEnabled && _failedAttempts >= wipeThreshold) {
        await _wipeData();
        return AuthResult(message: 'Security Alert: All data has been wiped.');
      }

      Duration? lockoutDuration;
      if (_failedAttempts > 10)
        lockoutDuration = const Duration(minutes: 15);
      else if (_failedAttempts > 7)
        lockoutDuration = const Duration(minutes: 5);
      else if (_failedAttempts > 5)
        lockoutDuration = const Duration(minutes: 1);
      else if (_failedAttempts > 3) lockoutDuration = const Duration(seconds: 15);

      if (lockoutDuration != null) {
        _lockoutEndTime = DateTime.now().add(lockoutDuration);
        await _saveFailureState();
        return AuthResult(message: 'Too many failed attempts.', lockoutUntil: _lockoutEndTime);
      } else {
        await _saveFailureState();
        return AuthResult(message: 'Incorrect password.');
      }
    }
  }

  // In auth_provider.dart - REPLACE changeMasterPassword

  /// Changes the master password by re-encrypting all data with a new key.
  /// Returns true if the password was changed successfully.
  Future<bool> changeMasterPassword(String currentPassword, String newPassword) async {
    try {
      // Verify the current password using our proper verification method
      final verifyResult = await verifyPassword(currentPassword);
      if (!verifyResult.success) {
        return false;
      }

      // Change the password in secure storage
      await _storageService.changeMasterPassword(currentPassword, newPassword);

      // Keep the app unlocked with the new credentials
      _isUnlocked = true;
      notifyListeners();

      return true;
    } catch (e, stackTrace) {
      return false;
    }
  }
  void setUnlockedState(bool value) {
    _isUnlocked = value;
    notifyListeners();
  }
}