// lib/widgets/dismissible_delete_background.dart

import 'package:athenkey/utils/app_theme.dart';
import 'package:flutter/material.dart';

import '../models/otp_account.dart';

class DismissibleDeleteBackground extends StatelessWidget {
  final OtpType accountType;

  const DismissibleDeleteBackground({
    super.key,
    required this.accountType,
  });

  // Calculate exact card height to match OTP tile dimensions
  double _getCardHeight() {
    const double headerHeight = 72.0;
    const double codeAreaHeight = 44.0;
    const double progressBarHeight = 4.0;
    const double spacing = AppTheme.spaceSmall;

    return headerHeight + codeAreaHeight + spacing + progressBarHeight;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMedium,
        vertical: AppTheme.spaceSmall,
      ),
      child: Container(
        height: _getCardHeight(),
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
        child: Stack(
          children: [
            // Animated ripple effect background
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                child: CustomPaint(
                  painter: _RipplePainter(
                    color: Colors.white.withOpacity(0.1),
                  ),
                ),
              ),
            ),

            // Delete icon and label
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceLarge,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Icon(
                      Icons.delete_forever_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Delete',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Ripple effect custom painter for delete background
class _RipplePainter extends CustomPainter {
  final Color color;

  _RipplePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Draw concentric circles for ripple effect
    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(
        Offset(size.width * 0.85, size.height * 0.5),
        20.0 * i,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter oldDelegate) => false;
}