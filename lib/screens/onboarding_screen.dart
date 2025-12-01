// lib/screens/onboarding_screen.dart

import 'package:athenkey/screens/auth_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  bool _isLastPage = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', true);

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AuthWrapper()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _isLastPage = index == 3;
                  });
                },
                children: const [
                  _OnboardingPage(
                    icon: Icons.vpn_key_outlined,
                    title: 'Your Digital Fortress',
                    subtitle: 'AthenKey is built on a foundation of security. Your data is encrypted with a single Master Password that only you know.',
                  ),
                  _OnboardingPage(
                    icon: Icons.qr_code_scanner_outlined,
                    title: 'Add Accounts Easily',
                    subtitle: 'Secure your online life by adding 2FA accounts. Simply scan a QR code or enter the key manually to get started.',
                  ),
                  _OnboardingPage(
                    icon: Icons.touch_app_outlined,
                    title: 'Tap to Copy',
                    subtitle: 'When you need a code, just tap the account card. The code is instantly copied to your clipboard, ready to paste.',
                  ),
                  _OnboardingPage(
                    icon: Icons.backup_outlined,
                    title: 'Secure Backups',
                    subtitle: 'Never lose access. You can export your accounts into an encrypted backup file, protected by a separate password.',
                  ),
                ],
              ),
            ),
            Container(
              height: 80,
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _completeOnboarding,
                    child: const Text('SKIP'),
                  ),
                  SmoothPageIndicator(
                    controller: _pageController,
                    count: 4,
                    effect: WormEffect(
                      spacing: 16,
                      dotColor: Colors.grey.shade400,
                      activeDotColor: Theme.of(context).colorScheme.primary,
                    ),
                    onDotClicked: (index) => _pageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeIn,
                    ),
                  ),
                  _isLastPage
                      ? TextButton(
                    onPressed: _completeOnboarding,
                    child: const Text('GET STARTED'),
                  )
                      : IconButton(
                    icon: const Icon(Icons.arrow_forward_ios),
                    onPressed: () {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeIn,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 120,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 48),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}