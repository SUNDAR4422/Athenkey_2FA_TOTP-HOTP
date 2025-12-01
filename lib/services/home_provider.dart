// lib/services/home_provider.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:athenkey/models/otp_account.dart';
import 'package:athenkey/services/secure_storage_service.dart';

class HomeProvider with ChangeNotifier {
  final SecureStorageService _storageService = SecureStorageService.instance;
  static const String _orderKey = 'account_order';

  List<OtpAccount> _accounts = [];
  bool _isLoading = false;
  String _searchQuery = '';
  Timer? _timer;

  bool _isReorderMode = false;
  final Set<String> _selectedAccountIds = {};

  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  List<OtpAccount> get accounts => _accounts;
  bool get isReorderMode => _isReorderMode;
  Set<String> get selectedAccountIds => _selectedAccountIds;

  List<OtpAccount> get filteredAccounts {
    if (_searchQuery.isEmpty) return _accounts;
    final query = _searchQuery.toLowerCase();
    return _accounts.where((account) =>
    account.issuer.toLowerCase().contains(query) ||
        account.accountName.toLowerCase().contains(query)).toList();
  }

  void enableReorderMode(String firstSelectedId) {
    _isReorderMode = true;
    _selectedAccountIds.add(firstSelectedId);
    notifyListeners();
  }

  void disableReorderMode() {
    _isReorderMode = false;
    _selectedAccountIds.clear();
    notifyListeners();
  }

  void toggleAccountSelection(String accountId) {
    if (_selectedAccountIds.contains(accountId)) {
      _selectedAccountIds.remove(accountId);
    } else {
      _selectedAccountIds.add(accountId);
    }
    if (_selectedAccountIds.isEmpty) {
      disableReorderMode();
    }
    notifyListeners();
  }

  Future<void> deleteSelectedAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedOrder = prefs.getStringList(_orderKey);

    for (String id in _selectedAccountIds) {
      await _storageService.deleteAccount(id);
      savedOrder?.remove(id);
    }

    if (savedOrder != null) {
      await prefs.setStringList(_orderKey, savedOrder);
    }

    disableReorderMode();
    await loadAccounts();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (_timer != null && _timer!.isActive) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      notifyListeners();
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> loadAccounts() async {
    _isLoading = true;
    notifyListeners();

    final loadedAccounts = await _storageService.getAccounts();
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedOrder = prefs.getStringList(_orderKey);

    if (savedOrder != null) {
      loadedAccounts.sort((a, b) {
        final indexA = savedOrder.indexOf(a.id);
        final indexB = savedOrder.indexOf(b.id);
        if (indexA == -1) return 1;
        if (indexB == -1) return -1;
        return indexA.compareTo(indexB);
      });
    }

    _accounts = loadedAccounts;
    _isLoading = false;

    if (_accounts.any((acc) => acc.type == OtpType.totp)) {
      _startTimer();
    } else {
      _stopTimer();
    }
    notifyListeners();
  }

  Future<void> reorderAccounts(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final OtpAccount item = _accounts.removeAt(oldIndex);
    _accounts.insert(newIndex, item);

    final List<String> newOrder = _accounts.map((acc) => acc.id).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_orderKey, newOrder);
    notifyListeners();
  }

  // Adds a new OTP account to storage and refreshes the account list
  Future<void> addAccount(OtpAccount account) async {
    await _storageService.addAccount(account);
    await loadAccounts();
  }

  Future<void> deleteAccount(String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? savedOrder = prefs.getStringList(_orderKey);
    if (savedOrder != null) {
      savedOrder.remove(accountId);
      await prefs.setStringList(_orderKey, savedOrder);
    }

    await _storageService.deleteAccount(accountId);
    await loadAccounts();
  }

  Future<void> updateAccount(OtpAccount updatedAccount) async {
    await _storageService.updateAccount(updatedAccount);
    await loadAccounts();
  }

  Future<void> incrementHotpCounter(String accountId) async {
    final index = _accounts.indexWhere((acc) => acc.id == accountId);
    if (index == -1) return;

    final account = _accounts[index];
    final updatedAccount = account.copyWith(
      counter: account.counter + 1,
    );

    _accounts[index] = updatedAccount;
    await _storageService.updateAccount(updatedAccount);
  }
}