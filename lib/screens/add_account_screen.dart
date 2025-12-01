// lib/screens/add_account_screen.dart

import 'package:flutter/material.dart';
import 'package:athenkey/screens/manual_entry_screen.dart';
import 'package:athenkey/screens/qr_scanner_screen.dart';
import 'package:athenkey/utils/custom_page_route.dart';
import 'package:provider/provider.dart';
import 'package:athenkey/services/home_provider.dart';
import 'package:athenkey/models/otp_account.dart';
import 'package:otp/otp.dart' as otp_lib;

class AddAccountScreen extends StatelessWidget {
  const AddAccountScreen({super.key});

  // Parses an otpauth:// URI and creates a new OTP account
  Future<void> _handleQrScan(BuildContext context, String uri) async {
    if (!uri.startsWith('otpauth://')) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Expanded(child: Text('Invalid QR code format')),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    try {
      final parsedUri = Uri.parse(uri);

      // Extract type
      final typeStr = parsedUri.host.toLowerCase();
      final type = typeStr == 'totp' ? OtpType.totp : OtpType.hotp;

      // Extract label
      String pathSegment = parsedUri.path;
      if (pathSegment.startsWith('/')) {
        pathSegment = pathSegment.substring(1);
      }

      final labelParts = pathSegment.split(':');
      String issuer = parsedUri.queryParameters['issuer'] ?? '';
      String accountName = pathSegment;

      if (labelParts.length == 2) {
        if (issuer.isEmpty) issuer = labelParts[0];
        accountName = labelParts[1];
      } else if (labelParts.length == 1) {
        accountName = labelParts[0];
      }

      // Extract parameters
      final secret = parsedUri.queryParameters['secret'] ?? '';
      final algorithmStr = (parsedUri.queryParameters['algorithm'] ?? 'SHA1').toUpperCase();
      final digits = int.tryParse(parsedUri.queryParameters['digits'] ?? '6') ?? 6;
      final period = int.tryParse(parsedUri.queryParameters['period'] ?? '30') ?? 30;
      final counter = int.tryParse(parsedUri.queryParameters['counter'] ?? '0') ?? 0;

      if (secret.isEmpty) {
        throw Exception('Secret key is missing');
      }

      // Map algorithm
      otp_lib.Algorithm algorithm = otp_lib.Algorithm.SHA1;
      switch (algorithmStr) {
        case 'SHA256':
          algorithm = otp_lib.Algorithm.SHA256;
          break;
        case 'SHA512':
          algorithm = otp_lib.Algorithm.SHA512;
          break;
        default:
          algorithm = otp_lib.Algorithm.SHA1;
      }

      // Create account
      final newAccount = OtpAccount(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        issuer: issuer.isEmpty ? 'Unknown' : issuer,
        accountName: accountName.isEmpty ? 'Account' : accountName,
        secret: secret.trim().replaceAll(' ', '').toUpperCase(),
        digits: digits,
        period: period,
        algorithm: algorithm,
        type: type,
        counter: counter,
        timeOffsetSeconds: 0,
      );

      // Save account
      if (context.mounted) {
        await Provider.of<HomeProvider>(context, listen: false).addAccount(newAccount);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text('${newAccount.issuer} added successfully!')),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        // Navigate back to home
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add account: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Account'),
        centerTitle: false,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),

              // Scan QR Code Button
              SizedBox(
                height: 64,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Open QR Scanner and await result
                    final String? scannedCode = await Navigator.of(context).push<String>(
                      FadePageRoute(child: const QrScannerScreen()),
                    );

                    // Process QR code if we got one
                    if (scannedCode != null && scannedCode.isNotEmpty && context.mounted) {
                      await _handleQrScan(context, scannedCode);
                    }
                  },
                  icon: const Icon(Icons.qr_code_scanner, size: 28),
                  label: const Text(
                    'Scan QR Code',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Manual Entry Button
              SizedBox(
                height: 64,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      FadePageRoute(child: const ManualEntryScreen()),
                    );
                  },
                  icon: const Icon(Icons.keyboard, size: 28),
                  label: const Text(
                    'Enter a key manually',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),

              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }
}