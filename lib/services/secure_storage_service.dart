// lib/services/secure_storage_service.dart

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:athenkey/models/otp_account.dart';
import 'package:pointycastle/export.dart' as pc;
import 'package:shared_preferences/shared_preferences.dart';

/// Helper class to pass parameters to the background isolate for key derivation.
class _DeriveKeyParams {
  final String password;
  final Uint8List salt;
  final int iterations;
  _DeriveKeyParams({required this.password, required this.salt, required this.iterations});
}

/// This function runs in a separate isolate to prevent UI freezes.
/// It performs the heavy computation of deriving the encryption key.
Future<Uint8List> _deriveKeyInBackground(_DeriveKeyParams params) async {
  const int keyLengthBytes = 32; // Corresponds to AES-256
  final keyDerivator = pc.PBKDF2KeyDerivator(pc.HMac(pc.SHA256Digest(), 64))
    ..init(pc.Pbkdf2Parameters(params.salt, params.iterations, keyLengthBytes));
  return keyDerivator.process(Uint8List.fromList(utf8.encode(params.password)));
}

class SecureStorageService {
  // --- Singleton Pattern ---
  // This ensures there's only one instance of this service throughout the app.
  SecureStorageService._internal();
  static final SecureStorageService _instance = SecureStorageService._internal();
  static SecureStorageService get instance => _instance;

  final _storage = const FlutterSecureStorage();

  // --- Secure Storage Keys ---
  static const _accountsKey = 'totp_accounts';
  static const _saltKey = 'master_salt';
  static const _sessionKeyStorageKey = 'session_key';
  static const _accountsSignatureKey = 'totp_accounts_signature';
  static const _backupPasswordKey = 'backup_password';
  static const _pbkdf2IterationsKey = 'pbkdf2_iterations';

  // --- In-Memory State ---
  // The derived encryption key is stored here only while the app is unlocked.
  encrypt.Key? _inMemorySessionKey;
  encrypt.Encrypter? _encrypter;

  // --- Performance Tuning for Key Derivation ---
  // This is the value we adjusted. It provides a good balance between security
  // (making brute-force attacks slow) and performance (fast app unlocks).
  static const _newIterations = 25000;
  // This is kept for migrating users from an older, slower version of the app.
  static const _oldIterations = 100000;

  /// Derives an encryption key from a password and salt using PBKDF2.
  /// This is offloaded to a background isolate using `compute`.
  Future<encrypt.Key> _deriveKey(String password, Uint8List salt, {int iterations = _newIterations}) async {
    final params = _DeriveKeyParams(password: password, salt: salt, iterations: iterations);
    final keyBytes = await compute(_deriveKeyInBackground, params);
    return encrypt.Key(keyBytes);
  }

  /// Locks the app by clearing the in-memory session key.
  Future<void> lockApp() async {
    _inMemorySessionKey = null;
    _encrypter = null;
  }

  /// Unlocks the app using a session key stored for biometric authentication.
  Future<bool> unlockWithBiometrics() async {
    final keyBase64 = await _storage.read(key: _sessionKeyStorageKey);
    if (keyBase64 == null) return false;

    final key = encrypt.Key(base64.decode(keyBase64));
    _inMemorySessionKey = key;
    _encrypter = encrypt.Encrypter(encrypt.AES(key));
    return true;
  }

  /// Checks if the app has been set up with a master password.
  Future<bool> isAppConfigured() async {
    return await _storage.containsKey(key: _saltKey);
  }

  /// Sets up the master password for the first time.
  Future<void> setupMasterPassword(String password) async {
    // Generate a random salt for this user.
    final salt = encrypt.IV.fromSecureRandom(16).bytes;
    // Derive the key using the new, faster iteration count.
    final key = await _deriveKey(password, salt, iterations: _newIterations);

    await _storage.write(key: _saltKey, value: base64.encode(salt));

    _inMemorySessionKey = key;
    _encrypter = encrypt.Encrypter(encrypt.AES(key));

    // Save an empty list of accounts to initialize the storage.
    await _saveAccounts([]);
    // Save the derived key so it can be used for biometric unlock.
    await _storage.write(key: _sessionKeyStorageKey, value: base64.encode(key.bytes));

    // Store the iteration count so we know how to derive the key next time.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pbkdf2IterationsKey, _newIterations);
  }

  /// Unlocks the app by deriving the key from the provided password.
  Future<bool> unlockApp(String password) async {
    if (_inMemorySessionKey != null) return true;

    final saltBase64 = await _storage.read(key: _saltKey);
    if (saltBase64 == null) return false;
    final salt = base64.decode(saltBase64);

    final prefs = await SharedPreferences.getInstance();
    final int? savedIterations = prefs.getInt(_pbkdf2IterationsKey);

    // This is the normal unlock path for users who are already on the new system.
    if (savedIterations != null) {
      try {
        final key = await _deriveKey(password, salt, iterations: savedIterations);
        await _testAndSetKey(key);
        return true;
      } catch (e) {
        return false;
      }
    }
    // This is the one-time migration path for users from the older, slower system.
    else {
      try {
        // 1. Verify the password using the old, slow iteration count.
        final oldKey = await _deriveKey(password, salt, iterations: _oldIterations);
        await _testAndSetKey(oldKey); // This also checks data integrity

        final accounts = await getAccounts();

        // 2. Derive a NEW key with the faster iteration count.
        final newKey = await _deriveKey(password, salt, iterations: _newIterations);
        _inMemorySessionKey = newKey;
        _encrypter = encrypt.Encrypter(encrypt.AES(newKey));

        // 3. Re-save the accounts, which will encrypt them with the NEW key.
        await _saveAccounts(accounts);
        await _storage.write(key: _sessionKeyStorageKey, value: base64.encode(newKey.bytes));

        // 4. Save the new iteration count so we use the fast path next time.
        await prefs.setInt(_pbkdf2IterationsKey, _newIterations);

        return true;
      } catch (e) {
        return false;
      }
    }
  }

  /// Verifies that a derived key can correctly decrypt the data and that the data hasn't been tampered with.
  Future<void> _testAndSetKey(encrypt.Key key) async {
    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    final encryptedData = await _storage.read(key: _accountsKey);

    if (encryptedData != null) {
      final savedSignatureBase64 = await _storage.read(key: _accountsSignatureKey);
      if (savedSignatureBase64 != null) {
        // Create an HMAC signature of the encrypted data using the derived key.
        final hmac = pc.HMac(pc.SHA256Digest(), 64)..init(pc.KeyParameter(key.bytes));
        final calculatedSignature = hmac.process(Uint8List.fromList(utf8.encode(encryptedData)));
        // If the calculated signature doesn't match the saved one, the data is corrupt or the key is wrong.
        if (base64.encode(calculatedSignature) != savedSignatureBase64) {
          throw Exception("Integrity check failed during key test.");
        }
      }
    }

    // If the check passes, store the key in memory for the current session.
    _inMemorySessionKey = key;
    _encrypter = encrypter;
    await _storage.write(key: _sessionKeyStorageKey, value: base64.encode(key.bytes));
  }

  /// Retrieves and decrypts the list of OTP accounts from storage.
  Future<List<OtpAccount>> getAccounts() async {
    if (_inMemorySessionKey == null || _encrypter == null) throw Exception("App is locked.");
    final encryptedData = await _storage.read(key: _accountsKey);
    if (encryptedData == null) return [];

    // Verify data integrity using the HMAC signature.
    final savedSignatureBase64 = await _storage.read(key: _accountsSignatureKey);
    if (savedSignatureBase64 == null) {
      // Old data format - signature will be generated on the next save
    } else {
      final hmac = pc.HMac(pc.SHA256Digest(), 64)..init(pc.KeyParameter(_inMemorySessionKey!.bytes));
      final calculatedSignature = hmac.process(Uint8List.fromList(utf8.encode(encryptedData)));
      if (base64.encode(calculatedSignature) != savedSignatureBase64) {
        throw Exception("Data integrity check failed! Data may be corrupt or tampered with.");
      }
    }

    // Decrypt the data.
    final parts = encryptedData.split(':');
    final iv = encrypt.IV(base64.decode(parts[0]));
    final encrypted = encrypt.Encrypted(base64.decode(parts[1]));
    final decryptedJson = _encrypter!.decrypt(encrypted, iv: iv);

    // Parse the JSON back into a list of OtpAccount objects.
    final List<dynamic> decodedList = json.decode(decryptedJson);
    return decodedList.map((item) => OtpAccount.fromMap(item)).toList();
  }

  /// Encrypts and saves the list of accounts to secure storage.
  Future<void> _saveAccounts(List<OtpAccount> accounts) async {
    if (_inMemorySessionKey == null || _encrypter == null) throw Exception("App is locked.");

    // 1. Convert the list of objects to a JSON string.
    final List<Map<String, dynamic>> maps = accounts.map((acc) => acc.toMap()).toList();
    final jsonToEncrypt = json.encode(maps);

    // 2. Encrypt the JSON string using AES.
    final iv = encrypt.IV.fromSecureRandom(16);
    final encryptedList = _encrypter!.encrypt(jsonToEncrypt, iv: iv);
    final dataToStore = '${base64.encode(iv.bytes)}:${encryptedList.base64}';

    // 3. Create an HMAC signature of the encrypted data.
    final hmac = pc.HMac(pc.SHA256Digest(), 64)..init(pc.KeyParameter(_inMemorySessionKey!.bytes));
    final signature = hmac.process(Uint8List.fromList(utf8.encode(dataToStore)));

    // 4. Save both the encrypted data and its signature.
    await _storage.write(key: _accountsKey, value: dataToStore);
    await _storage.write(key: _accountsSignatureKey, value: base64.encode(signature));
  }

  // --- CRUD Operations ---

  Future<void> addAccount(OtpAccount newAccount) async {
    if (_inMemorySessionKey == null) throw Exception("App is locked.");
    final accounts = await getAccounts();
    accounts.add(newAccount);
    await _saveAccounts(accounts);
  }

  Future<void> deleteAccount(String accountId) async {
    if (_inMemorySessionKey == null) throw Exception("App is locked.");
    final accounts = await getAccounts();
    accounts.removeWhere((account) => account.id == accountId);
    await _saveAccounts(accounts);
  }

  Future<void> updateAccount(OtpAccount updatedAccount) async {
    if (_inMemorySessionKey == null) throw Exception("App is locked.");
    final accounts = await getAccounts();
    final index = accounts.indexWhere((account) => account.id == updatedAccount.id);
    if (index != -1) {
      accounts[index] = updatedAccount;
      await _saveAccounts(accounts);
    }
  }

  Future<void> incrementHotpCounter(String accountId) async {
    if (_inMemorySessionKey == null) throw Exception("App is locked.");
    final accounts = await getAccounts();
    final index = accounts.indexWhere((account) => account.id == accountId);
    if (index != -1 && accounts[index].type == OtpType.hotp) {
      final oldAccount = accounts[index];
      final newAccount = OtpAccount(
        id: oldAccount.id, issuer: oldAccount.issuer, accountName: oldAccount.accountName,
        secret: oldAccount.secret, digits: oldAccount.digits, period: oldAccount.period,
        algorithm: oldAccount.algorithm, type: oldAccount.type,
        counter: oldAccount.counter + 1, timeOffsetSeconds: oldAccount.timeOffsetSeconds,
      );
      accounts[index] = newAccount;
      await _saveAccounts(accounts);
    }
  }

  // --- Backup & Restore ---

  Future<String> exportEncryptedData(String backupPassword) async {
    final accounts = await getAccounts();
    if (accounts.isEmpty) throw Exception("No accounts to export.");

    final List<Map<String, dynamic>> maps = accounts.map((acc) => acc.toMap()).toList();
    final jsonToEncrypt = json.encode(maps);

    // Create a new salt and key specifically for this backup.
    final salt = encrypt.IV.fromSecureRandom(16).bytes;
    final key = await _deriveKey(backupPassword, salt);
    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    final iv = encrypt.IV.fromSecureRandom(16);
    final encryptedData = encrypter.encrypt(jsonToEncrypt, iv: iv);

    // Package everything needed for decryption into a single JSON object.
    final backupData = {
      'salt': base64.encode(salt),
      'iv': base64.encode(iv.bytes),
      'data': encryptedData.base64,
    };
    return json.encode(backupData);
  }

  Future<int> importEncryptedData(String backupJson, String backupPassword) async {
    final Map<String, dynamic> backupData = json.decode(backupJson);
    final salt = base64.decode(backupData['salt']);
    final iv = encrypt.IV(base64.decode(backupData['iv']));
    final encryptedContent = encrypt.Encrypted(base64.decode(backupData['data']));

    // Re-derive the backup key using the backup password and the salt from the file.
    final key = await _deriveKey(backupPassword, salt);
    String decryptedJson;
    try {
      final encrypter = encrypt.Encrypter(encrypt.AES(key));
      decryptedJson = encrypter.decrypt(encryptedContent, iv: iv);
    } catch (e) {
      // This will fail if the password is wrong.
      throw Exception("Invalid password or corrupt backup file.");
    }

    // Merge imported accounts with existing accounts, avoiding duplicates.
    final List<dynamic> decodedList = json.decode(decryptedJson);
    final List<OtpAccount> importedAccounts = decodedList.map((item) => OtpAccount.fromMap(item)).toList();
    final currentAccounts = await getAccounts();
    final Set<String> currentSecrets = currentAccounts.map((e) => e.secret).toSet();
    int newAccountsAdded = 0;
    for (final importedAccount in importedAccounts) {
      if (!currentSecrets.contains(importedAccount.secret)) {
        currentAccounts.add(importedAccount);
        newAccountsAdded++;
      }
    }
    await _saveAccounts(currentAccounts);
    return newAccountsAdded;
  }

  // --- Danger Zone ---

  Future<void> wipeAllData() async {
    await _storage.deleteAll();
  }

  // Add to secure_storage_service.dart

  /// Changes the master password by re-encrypting all data with a new key
  Future<void> changeMasterPassword(String currentPassword, String newPassword) async {
    // 1. Verify we're unlocked and have current data
    if (_inMemorySessionKey == null || _encrypter == null) {
      throw Exception("App must be unlocked to change password");
    }

    // 2. Get all current accounts (already decrypted with current key)
    final accounts = await getAccounts();

    // 3. Get the current salt
    final saltBase64 = await _storage.read(key: _saltKey);
    if (saltBase64 == null) {
      throw Exception("Salt not found");
    }
    final oldSalt = base64.decode(saltBase64);

    // 4. Verify current password one more time
    final oldKey = await _deriveKey(currentPassword, oldSalt, iterations: _newIterations);
    if (base64.encode(oldKey.bytes) != base64.encode(_inMemorySessionKey!.bytes)) {
      throw Exception("Current password verification failed");
    }

    // 5. Generate NEW salt for the new password
    final newSalt = encrypt.IV.fromSecureRandom(16).bytes;

    // 6. Derive NEW key from the new password
    final newKey = await _deriveKey(newPassword, newSalt, iterations: _newIterations);

    // 7. Update the in-memory key and encrypter
    _inMemorySessionKey = newKey;
    _encrypter = encrypt.Encrypter(encrypt.AES(newKey));

    // 8. Save the new salt
    await _storage.write(key: _saltKey, value: base64.encode(newSalt));

    // 9. Re-encrypt all accounts with the NEW key
    await _saveAccounts(accounts);

    // 10. Update the session key for biometrics
    await _storage.write(key: _sessionKeyStorageKey, value: base64.encode(newKey.bytes));
  }

  Future<String?> getSalt() async {
    return await _storage.read(key: _saltKey);
  }

  /// Gets the stored session key for comparison (public access for verification)
  Future<String?> getStoredSessionKey() async {
    return await _storage.read(key: _sessionKeyStorageKey);
  }

  /// Derives a key from password (exposed for verification purposes)
  Future<encrypt.Key> deriveKeyFromPassword(String password, Uint8List salt, int iterations) async {
    return await _deriveKey(password, salt, iterations: iterations);
  }
}