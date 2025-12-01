// lib/services/settings_provider.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async'; // For completer

class SettingsProvider with ChangeNotifier {
  static const String _keyBiometrics = 'biometrics_enabled';
  static const String _keyWipe = 'wipe_enabled';
  static const String _keyHideCodes = 'hide_codes'; // Added for Hide Codes feature
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyAutoLockTimeout = 'auto_lock_timeout';

  // Status flag to track initialization
  bool _initialized = false;
  final Completer<void> _initializedCompleter = Completer<void>();
  Future<void> get initialized => _initializedCompleter.future;

  bool _isBiometricsEnabled = false;
  bool _isWipeEnabled = false;
  bool _hideCodesEnabled = false; // Hide Codes state variable
  ThemeMode _themeMode = ThemeMode.system;
  Duration _autoLockTimeout = const Duration(minutes: 5);

  bool get isBiometricsEnabled => _isBiometricsEnabled;
  bool get isWipeEnabled => _isWipeEnabled;
  bool get hideCodesEnabled => _hideCodesEnabled; // Hide Codes getter
  ThemeMode get themeMode => _themeMode;
  Duration get autoLockTimeout => _autoLockTimeout;
  bool get isInitialized => _initialized;

  // Constructor automatically loads settings on initialization
  SettingsProvider() {
    _loadSettingsInternal();
  }

  // Internal method to handle loading settings from shared preferences
  Future<void> _loadSettingsInternal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isBiometricsEnabled = prefs.getBool(_keyBiometrics) ?? false;
      _isWipeEnabled = prefs.getBool(_keyWipe) ?? false;
      _hideCodesEnabled = prefs.getBool(_keyHideCodes) ?? false;
      _themeMode = ThemeMode.values[prefs.getInt(_keyThemeMode) ?? ThemeMode.system.index];
      _autoLockTimeout = Duration(minutes: prefs.getInt(_keyAutoLockTimeout) ?? 5);

      _initialized = true;
      if (!_initializedCompleter.isCompleted) {
        _initializedCompleter.complete();
      }

      notifyListeners();
    } catch (e) {
      if (!_initializedCompleter.isCompleted) {
        _initializedCompleter.completeError(e);
      }
    }
  }

  // Public method for backward compatibility
  Future<void> loadSettings() async {
    await _loadSettingsInternal();
  }

  // Sets biometric authentication preference with proper error handling
  Future<void> setBiometricsEnabled(bool value) async {
    try {
      _isBiometricsEnabled = value;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyBiometrics, value);
      notifyListeners();
    } catch (e) {
      // Revert to previous state if save fails
      _isBiometricsEnabled = !value;
      notifyListeners();
      throw e; // Re-throw for UI to handle
    }
  }

  Future<void> setWipeEnabled(bool value) async {
    try {
      _isWipeEnabled = value;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyWipe, value);
      notifyListeners();
    } catch (e) {
      _isWipeEnabled = !value;
      notifyListeners();
      throw e;
    }
  }

  // Sets hide codes preference with error handling
  Future<void> setHideCodesEnabled(bool value) async {
    try {
      _hideCodesEnabled = value;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHideCodes, value);
      notifyListeners();
    } catch (e) {
      _hideCodesEnabled = !value;
      notifyListeners();
      throw e;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    try {
      _themeMode = mode;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyThemeMode, mode.index);
      notifyListeners();
    } catch (e) {
      throw e;
    }
  }

  Future<void> setAutoLockTimeout(Duration timeout) async {
    try {
      _autoLockTimeout = timeout;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyAutoLockTimeout, timeout.inMinutes);
      notifyListeners();
    } catch (e) {
      throw e;
    }
  }

  // Verifies that settings are correctly persisted to storage
  Future<bool> verifySettingsPersistence() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedBiometrics = prefs.getBool(_keyBiometrics);
      final storedWipe = prefs.getBool(_keyWipe);
      final storedHideCodes = prefs.getBool(_keyHideCodes);

      // Return true if the stored values match the in-memory values
      return storedBiometrics == _isBiometricsEnabled &&
          storedWipe == _isWipeEnabled &&
          storedHideCodes == _hideCodesEnabled;
    } catch (e) {
      return false;
    }
  }
}