// lib/screens/home_screen.dart

import 'package:athenkey/models/otp_account.dart';
import 'package:athenkey/screens/add_account_screen.dart';
import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/services/home_provider.dart';
import 'package:athenkey/services/settings_provider.dart';
import 'package:athenkey/utils/app_theme.dart';
import 'package:athenkey/utils/app_widgets.dart';
import 'package:athenkey/utils/custom_page_route.dart';
import 'package:athenkey/widgets/otp_code_tile.dart';
import 'package:athenkey/widgets/otp_code_tile_skeleton.dart';
import 'package:athenkey/widgets/search_bar_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<HomeProvider>(context, listen: false).loadAccounts();
      _promptForBiometricsIfFirstTime();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Toggle code visibility with haptic feedback
  Future<void> _toggleHideCodes() async {
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    HapticFeedback.lightImpact();
    await settings.setHideCodesEnabled(!settings.hideCodesEnabled);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppWidgets.snackBar(
          message: settings.hideCodesEnabled
              ? 'Codes hidden for privacy'
              : 'Codes now visible',
        ),
      );
    }
  }

  Future<void> _promptForBiometricsIfFirstTime() async {
    final prefs = await SharedPreferences.getInstance();
    final bool hasPrompted = prefs.getBool('hasPromptedForBiometrics') ?? false;

    if (!hasPrompted) {
      if (!mounted) return;
      await _showBiometricSetupDialog();
      await prefs.setBool('hasPromptedForBiometrics', true);
    }
  }

  Future<void> _showBiometricSetupDialog() async {
    final settings = Provider.of<SettingsProvider>(context, listen: false);

    final result = await AppWidgets.showConfirmationDialog(
      context: context,
      title: 'Enable Biometric Unlock',
      message: 'Would you like to use Face ID or Fingerprint for faster, secure logins?',
      confirmText: 'Yes, Enable',
      cancelText: 'No Thanks',
      icon: Icons.fingerprint,
    );

    if (result == true) {
      try {
        final bool didAuth = await _localAuth.authenticate(
          localizedReason: 'Please authenticate to enable biometric unlock',
          options: const AuthenticationOptions(biometricOnly: true),
        );

        if (mounted) {
          if (didAuth) {
            await settings.setBiometricsEnabled(true);
            ScaffoldMessenger.of(context).showSnackBar(
              AppWidgets.snackBar(message: 'Biometrics enabled successfully!'),
            );
          } else {
            await settings.setBiometricsEnabled(false);
            ScaffoldMessenger.of(context).showSnackBar(
              AppWidgets.snackBar(
                message: 'Biometric authentication failed.',
                isError: true,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          await settings.setBiometricsEnabled(false);
          ScaffoldMessenger.of(context).showSnackBar(
            AppWidgets.snackBar(
              message: 'Error enabling biometrics.',
              isError: true,
            ),
          );
        }
      }
    } else if (result == false) {
      await settings.setBiometricsEnabled(false);
    }
  }

  void _lockApp() {
    if (mounted) {
      Provider.of<HomeProvider>(context, listen: false).disableReorderMode();
      Provider.of<AuthProvider>(context, listen: false).lockApp();
    }
  }

  AppBar _buildReorderAppBar(HomeProvider homeProvider, ThemeData theme) {
    final selectedCount = homeProvider.selectedAccountIds.length;

    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: 'Done',
        onPressed: () {
          HapticFeedback.lightImpact();
          homeProvider.disableReorderMode();
        },
      ),
      title: Text(
        selectedCount == 0
            ? 'Select accounts'
            : '$selectedCount selected',
      ),
      actions: [
        if (selectedCount > 0)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Selected',
            onPressed: () async {
              HapticFeedback.mediumImpact();

              final confirmed = await AppWidgets.showConfirmationDialog(
                context: context,
                title: 'Delete Selected Accounts?',
                message: 'Are you sure you want to delete $selectedCount account(s)? This action cannot be undone.',
                confirmText: 'Delete',
                cancelText: 'Cancel',
                isDangerous: true,
                icon: Icons.delete_forever_rounded,
              );

              if (confirmed == true && mounted) {
                await homeProvider.deleteSelectedAccounts();
                ScaffoldMessenger.of(context).showSnackBar(
                  AppWidgets.snackBar(
                    message: '$selectedCount account(s) deleted',
                  ),
                );
              }
            },
          ),
      ],
    );
  }

  Widget _buildSecurityWarning() {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(AppTheme.spaceMedium),
        decoration: BoxDecoration(
          color: Colors.orange.shade900,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.shade900.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppTheme.spaceMedium),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.white,
              size: AppTheme.iconMedium,
            ),
            const SizedBox(width: AppTheme.spaceSmall),
            Expanded(
              child: Text(
                'Device security may be compromised. App security cannot be guaranteed.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDismissibleBackground(ThemeData theme, OtpAccount account) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMedium,
        vertical: AppTheme.spaceSmall,
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.error.withOpacity(0.7),
              theme.colorScheme.error,
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          border: Border.all(
            color: theme.colorScheme.error.withOpacity(0.5),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.error.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceLarge),
        child: const Icon(
          Icons.delete_forever_rounded,
          color: Colors.white,
          size: 40,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final homeProvider = context.watch<HomeProvider>();
    final settings = context.watch<SettingsProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: homeProvider.isReorderMode
          ? _buildReorderAppBar(homeProvider, theme)
          : null,
      body: homeProvider.isReorderMode
          ? _buildReorderableList(homeProvider, theme)
          : CustomScrollView(
        slivers: [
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
                'AthenKey',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              centerTitle: false,
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.lock_outline),
                tooltip: 'Lock App',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  _lockApp();
                },
              ),
            ],
          ),

          if (authProvider.isDeviceCompromised) _buildSecurityWarning(),

          SliverPersistentHeader(
            pinned: true,
            delegate: _FixedHeightDelegate(
              height: 72,
              child: Container(
                color: theme.scaffoldBackgroundColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: ModernSearchBar(
                  controller: _searchController,
                  onChanged: (query) => homeProvider.updateSearchQuery(query),
                ),
              ),
            ),
          ),

          _buildAccountList(homeProvider, theme),
        ],
      ),
      // FAB handled by MainScreen
      // floatingActionButton: homeProvider.isReorderMode
      //     ? null
      //     : FloatingActionButton(
      //   onPressed: () {
      //     Navigator.push(
      //       context,
      //       FadePageRoute(child: const AddAccountScreen()),
      //     );
      //   },
      //   tooltip: 'Add Account',
      //   child: const Icon(Icons.add),
      // ),
    );
  }

  Widget _buildReorderableList(HomeProvider provider, ThemeData theme) {
    if (provider.isLoading) {
      return ListView.builder(
        itemCount: 5,
        itemBuilder: (context, index) => const OtpCodeTileSkeleton(),
      );
    }

    final accounts = provider.filteredAccounts;

    if (accounts.isEmpty) {
      return _buildEmptyState(theme, provider);
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 100),
      itemCount: accounts.length,
      onReorder: (oldIndex, newIndex) {
        HapticFeedback.mediumImpact();
        provider.reorderAccounts(oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        final account = accounts[index];
        return OtpCodeTile(
          key: ValueKey(account.id),
          account: account,
        );
      },
    );
  }

  Widget _buildAccountList(HomeProvider provider, ThemeData theme) {
    if (provider.isLoading) {
      return SliverList(
        delegate: SliverChildBuilderDelegate(
              (context, index) => const OtpCodeTileSkeleton(),
          childCount: 5,
        ),
      );
    }

    final accounts = provider.filteredAccounts;

    if (accounts.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _buildEmptyState(theme, provider),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
            (context, index) {
          final account = accounts[index];

          return Dismissible(
            key: ValueKey(account.id),
            direction: DismissDirection.endToStart,
            background: _buildDismissibleBackground(theme, account),
            confirmDismiss: (direction) async {
              HapticFeedback.heavyImpact();

              final confirmed = await AppWidgets.showConfirmationDialog(
                context: context,
                title: 'Delete Account?',
                message: 'Are you sure you want to delete ${account.issuer} (${account.accountName})?',
                confirmText: 'Delete',
                cancelText: 'Cancel',
                isDangerous: true,
                icon: Icons.delete_forever_rounded,
              );

              return confirmed ?? false;
            },
            onDismissed: (direction) async {
              final issuer = account.issuer;
              await provider.deleteAccount(account.id);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  AppWidgets.snackBar(message: '$issuer deleted'),
                );
              }
            },
            child: OtpCodeTile(account: account),
          );
        },
        childCount: accounts.length,
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, HomeProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              provider.searchQuery.isNotEmpty
                  ? Icons.search_off_rounded
                  : Icons.key_off_rounded,
              size: 64,
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              provider.searchQuery.isNotEmpty
                  ? 'No accounts found'
                  : 'No accounts yet',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              provider.searchQuery.isNotEmpty
                  ? 'Try adjusting your search'
                  : "Tap '+' to add your first account",
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FixedHeightDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  _FixedHeightDelegate({required this.height, required this.child});

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox(height: height, child: child);
  }

  @override
  bool shouldRebuild(covariant _FixedHeightDelegate oldDelegate) {
    return height != oldDelegate.height || child != oldDelegate.child;
  }
}