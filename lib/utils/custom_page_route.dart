// lib/utils/custom_page_route.dart (New File)
import 'package:flutter/material.dart';

class FadePageRoute<T> extends PageRouteBuilder<T> {
  final Widget child;

  FadePageRoute({required this.child})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => child,
          transitionsBuilder: (context, animation, secondaryAnimation, page) {
            return FadeTransition(
              opacity: animation,
              child: page,
            );
          },
          transitionDuration: const Duration(milliseconds: 300),
        );
}