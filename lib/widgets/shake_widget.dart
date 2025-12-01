// lib/widgets/shake_widget.dart

import 'dart:math';
import 'package:flutter/material.dart';

class ShakeWidget extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final double shakeOffset;
  const ShakeWidget(
      {required Key key,
        required this.child,
        this.duration = const Duration(milliseconds: 500),
        this.shakeOffset = 10.0})
      : super(key: key);
  @override
  ShakeWidgetState createState() => ShakeWidgetState();
}

class ShakeWidgetState extends State<ShakeWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  void shake() {
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Animate the widget horizontally using a sine wave for a smooth shake effect
    final sineValue = sin(4 * pi * _controller.value);
    return Transform.translate(
      offset: Offset(sineValue * widget.shakeOffset, 0),
      child: widget.child,
    );
  }
}