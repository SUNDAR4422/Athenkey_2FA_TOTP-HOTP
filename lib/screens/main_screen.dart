// lib/screens/main_screen.dart

import 'package:athenkey/screens/add_account_screen.dart';
import 'package:athenkey/screens/home_screen.dart';
import 'package:athenkey/screens/session_lock_screen.dart';
import 'package:athenkey/screens/settings_screen.dart';
import 'package:athenkey/services/auth_provider.dart';
import 'package:athenkey/services/home_provider.dart';
import 'package:athenkey/services/settings_provider.dart';
import 'package:athenkey/utils/custom_page_route.dart';
import 'package:athenkey/widgets/animated_fab.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:async';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  Timer? _inactivityTimer;
  Duration? _currentTimeout;

  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startInactivityTimer();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newTimeout = Provider.of<SettingsProvider>(context).autoLockTimeout;
    if (_currentTimeout != newTimeout) {
      _currentTimeout = newTimeout;
      _startInactivityTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inactivityTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (!mounted) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        if (!authProvider.isPerformingExternalAction) {
          _lockApp();
        }
        break;

      case AppLifecycleState.resumed:
        _startInactivityTimer();
        break;

      case AppLifecycleState.inactive:
        break;
    }
  }

  void _startInactivityTimer() {
    _inactivityTimer?.cancel();
    if (!mounted) return;

    final timeout = Provider.of<SettingsProvider>(context, listen: false).autoLockTimeout;
    if (timeout == Duration.zero) {
      return;
    }

    _inactivityTimer = Timer(timeout, _onInactivityTimeout);
  }

  void _onInactivityTimeout() {
    if (!mounted) return;
    _inactivityTimer?.cancel();

    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const SessionLockScreen()),
    ).then((_) {
      if (mounted) {
        _startInactivityTimer();
      }
    });
  }

  void _lockApp() {
    if (mounted) {
      Provider.of<HomeProvider>(context, listen: false).disableReorderMode();
      Provider.of<AuthProvider>(context, listen: false).lockApp();
    }
  }

  void _onItemTapped(int index) {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedIndex = index;
    });
    _startInactivityTimer();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _startInactivityTimer,
      onPanDown: (_) => _startInactivityTimer(),
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: _pages.elementAt(_selectedIndex),
        floatingActionButton: AnimatedFab(
          onPressed: () {
            _startInactivityTimer();
            Navigator.of(context).push(
              FadePageRoute(child: const AddAccountScreen()),
            );
          },
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                spreadRadius: 0,
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: BottomAppBar(
            shape: const CircularNotchedRectangle(),
            notchMargin: 8.0,
            elevation: 0.0,
            height: 70, // Increased height for better touch targets
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                _AnimatedTabItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  index: 0,
                  isSelected: _selectedIndex == 0,
                  onTap: () => _onItemTapped(0),
                ),
                const SizedBox(width: 80),
                _AnimatedTabItem(
                  icon: Icons.settings_rounded,
                  label: 'Settings',
                  index: 1,
                  isSelected: _selectedIndex == 1,
                  onTap: () => _onItemTapped(1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Animated navigation tab item with hover and selection states
class _AnimatedTabItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final int index;
  final bool isSelected;
  final VoidCallback onTap;

  const _AnimatedTabItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_AnimatedTabItem> createState() => _AnimatedTabItemState();
}

class _AnimatedTabItemState extends State<_AnimatedTabItem>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  bool _isPressed = false;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _iconScaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    _iconScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.12,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
    _controller.forward();
    HapticFeedback.selectionClick();
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSelected = widget.isSelected;

    final Color iconColor = isSelected
        ? theme.colorScheme.primary
        : _isHovered
        ? theme.colorScheme.primary.withOpacity(0.7)
        : theme.colorScheme.onSurfaceVariant;

    final Color labelColor = isSelected
        ? theme.colorScheme.primary
        : _isHovered
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;

    final Color backgroundColor = _isPressed
        ? theme.colorScheme.primaryContainer.withOpacity(0.3)
        : _isHovered
        ? theme.colorScheme.primaryContainer.withOpacity(0.15)
        : Colors.transparent;

    return Expanded(
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTapDown: _handleTapDown,
          onTapUp: _handleTapUp,
          onTapCancel: _handleTapCancel,
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnimation.value,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: _isHovered && !_isPressed
                        ? [
                      BoxShadow(
                        color: theme.colorScheme.primary.withOpacity(0.2),
                        blurRadius: 8,
                        spreadRadius: 0,
                      ),
                    ]
                        : null,
                  ),
                  // Stack layout with positioned indicator for better overflow control
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // Main content
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Icon with scale animation
                            Transform.scale(
                              scale: _isHovered
                                  ? _iconScaleAnimation.value
                                  : 1.0,
                              child: Icon(
                                widget.icon,
                                size: 24,
                                color: iconColor,
                              ),
                            ),

                            const SizedBox(height: 2),

                            // Label
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: labelColor,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : _isHovered
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                height: 1.2,
                              ),
                              child: Text(widget.label),
                            ),
                          ],
                        ),
                      ),

                      // Active selection indicator at bottom
                      if (isSelected)
                        Positioned(
                          bottom: 0,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutBack,
                            width: _isHovered ? 24 : 20,
                            height: 2.5,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}