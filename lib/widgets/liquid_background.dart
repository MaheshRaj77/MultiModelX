import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Animated floating liquid blobs that form the background.
class LiquidBackground extends StatefulWidget {
  final Widget child;

  const LiquidBackground({super.key, required this.child});

  @override
  State<LiquidBackground> createState() => _LiquidBackgroundState();
}

class _LiquidBackgroundState extends State<LiquidBackground>
    with TickerProviderStateMixin {
  late AnimationController _controller1;
  late AnimationController _controller2;
  late AnimationController _controller3;

  @override
  void initState() {
    super.initState();
    _controller1 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
    _controller2 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat(reverse: true);
    _controller3 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller1.dispose();
    _controller2.dispose();
    _controller3.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
      child: Stack(
        children: [
          // Liquid blob 1
          LiquidAnimatedBuilder(
            animation: _controller1,
            builder: (context, _) {
              return Positioned(
                top: 80 + sin(_controller1.value * pi * 2) * 40,
                right: -30 + cos(_controller1.value * pi * 2) * 30,
                child: _LiquidBlob(
                  size: 200,
                  color: AppTheme.accentBlue.withValues(alpha: 0.15),
                ),
              );
            },
          ),
          // Liquid blob 2
          LiquidAnimatedBuilder(
            animation: _controller2,
            builder: (context, _) {
              return Positioned(
                bottom: 200 + cos(_controller2.value * pi * 2) * 50,
                left: -40 + sin(_controller2.value * pi * 2) * 35,
                child: _LiquidBlob(
                  size: 250,
                  color: AppTheme.accentPurple.withValues(alpha: 0.12),
                ),
              );
            },
          ),
          // Liquid blob 3
          LiquidAnimatedBuilder(
            animation: _controller3,
            builder: (context, _) {
              return Positioned(
                top: 400 + sin(_controller3.value * pi * 2) * 30,
                right: 60 + cos(_controller3.value * pi * 2) * 40,
                child: _LiquidBlob(
                  size: 160,
                  color: AppTheme.accentPink.withValues(alpha: 0.10),
                ),
              );
            },
          ),
          // Main content
          widget.child,
        ],
      ),
    );
  }
}

class _LiquidBlob extends StatelessWidget {
  final double size;
  final Color color;

  const _LiquidBlob({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color,
            color.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }
}

/// LiquidAnimatedBuilder helper for use with AnimationController.
class LiquidAnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext, Widget?) builder;
  final Widget? child;

  const LiquidAnimatedBuilder({
    super.key,
    required Animation<double> animation,
    required this.builder,
    this.child,
  }) : super(listenable: animation);

  @override
  Widget build(BuildContext context) {
    return builder(context, child);
  }
}
