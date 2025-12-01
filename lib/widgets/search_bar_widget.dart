// lib/widgets/search_bar_widget.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ModernSearchBar extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const ModernSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  @override
  State<ModernSearchBar> createState() => _ModernSearchBarState();
}

class _ModernSearchBarState extends State<ModernSearchBar> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() => _isFocused = _focusNode.hasFocus);
    });
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _debounce?.cancel();
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _clearText() {
    HapticFeedback.lightImpact();
    widget.controller.clear();
    widget.onChanged('');
  }

  void _onDebouncedChange(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        widget.onChanged(query);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color accent = const Color(0xFF3B82F6);
    const double radius = 32.0;
    final bool hasText = widget.controller.text.isNotEmpty;

    final bool isActive = _isFocused || hasText;

    const Color lightThemeBackgroundColor = Colors.white;
    final Color lightThemeBorderColor = Colors.grey.shade300;
    final Color lightThemeIconColor = Colors.grey.shade600;
    final Color lightThemeHintColor = Colors.grey.shade500;

    const Color unfocusedDarkThemeBgColor = Color(0xFF1E1E1E);
    final Color focusedDarkThemeBgColor = Colors.grey.shade800.withOpacity(0.5);
    final Color unfocusedDarkThemeBorderColor = Colors.grey.shade800;
    const Color darkThemeIconColor = Colors.white70;

    return PopScope(
      canPop: !isActive,
      // Back button handling
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        // If the bar has focus, unfocus it (hides keyboard and cursor)
        if (_isFocused) {
          _focusNode.unfocus();
        }
        // If the bar has text, clear it
        if (hasText) {
          _clearText();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutBack,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: isActive
                ? accent
                : (isDark ? unfocusedDarkThemeBorderColor : lightThemeBorderColor),
            width: isActive ? 2.0 : 1.5,
          ),
          color: isDark
              ? (isActive ? focusedDarkThemeBgColor : unfocusedDarkThemeBgColor)
              : lightThemeBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: isActive
                  ? accent.withOpacity(0.3)
                  : (isDark ? Colors.black.withOpacity(0.2) : accent.withOpacity(0.1)),
              blurRadius: isActive ? 25 : 12,
              spreadRadius: isActive ? 3 : 0,
              offset: isActive ? const Offset(0, 8) : const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                // Search icon with scale animation
                AnimatedScale(
                  scale: isActive ? 1.1 : 1.0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Icon(
                      Icons.search_rounded,
                      color: isActive
                          ? accent
                          : (isDark ? darkThemeIconColor : lightThemeIconColor),
                    ),
                  ),
                ),

                const SizedBox(width: 4),

                // Text field
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    onChanged: _onDebouncedChange,
                    cursorColor: accent,
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Search...',
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      hintStyle: TextStyle(
                        color: isDark ? Colors.white54 : lightThemeHintColor,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),

                // Clear button with animations
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) {
                    return ScaleTransition(
                      scale: animation,
                      child: FadeTransition(
                        opacity: animation,
                        child: RotationTransition(
                          turns: Tween(begin: 0.5, end: 1.0).animate(animation),
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: hasText
                      ? IconButton(
                    key: const ValueKey('clearButton'),
                    icon: Icon(
                      Icons.close_rounded,
                      color: isDark ? darkThemeIconColor : lightThemeIconColor,
                    ),
                    onPressed: _clearText,
                  )
                      : const SizedBox(key: ValueKey('empty')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}