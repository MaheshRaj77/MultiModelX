import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Deep-space animated background — Apple visionOS style.
/// Large soft radial blobs drift slowly with parallax-feel motion.
/// Accepts an optional external [controller] to support lifecycle pause/resume.
class LiquidBackground extends StatefulWidget {
  final Widget? child;
  final AnimationController? controller;

  const LiquidBackground({super.key, this.child, this.controller});

  @override
  State<LiquidBackground> createState() => _LiquidBackgroundState();
}

class _LiquidBackgroundState extends State<LiquidBackground>
    with TickerProviderStateMixin {
  late AnimationController _c1;
  late AnimationController _c2;
  late AnimationController _c3;
  late AnimationController _c4;

  @override
  void initState() {
    super.initState();
    _c1 = AnimationController(vsync: this, duration: const Duration(seconds: 14))
      ..repeat(reverse: true);
    _c2 = AnimationController(vsync: this, duration: const Duration(seconds: 18))
      ..repeat(reverse: true);
    _c3 = AnimationController(vsync: this, duration: const Duration(seconds: 11))
      ..repeat(reverse: true);
    _c4 = AnimationController(vsync: this, duration: const Duration(seconds: 22))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c1.dispose();
    _c2.dispose();
    _c3.dispose();
    _c4.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return RepaintBoundary(
      child: Stack(
        children: [
          // Base deep-space gradient
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.4),
                radius: 1.4,
                colors: [
                  Color(0xFF0A0A22),
                  Color(0xFF060611),
                  Color(0xFF04040F),
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),

          // Blob 1 — large blue top-right
          LiquidAnimatedBuilder(
            animation: _c1,
            builder: (context, _) => Positioned(
              top: -80 + sin(_c1.value * pi * 2) * 60,
              right: -60 + cos(_c1.value * pi * 2) * 40,
              child: _GlowBlob(
                size: size.width * 0.85,
                color: AppTheme.accentBlue.withValues(alpha: 0.10),
                innerColor: AppTheme.accentBlue.withValues(alpha: 0.18),
              ),
            ),
          ),

          // Blob 2 — large purple bottom-left
          LiquidAnimatedBuilder(
            animation: _c2,
            builder: (context, _) => Positioned(
              bottom: -100 + cos(_c2.value * pi * 2) * 70,
              left: -80 + sin(_c2.value * pi * 2) * 50,
              child: _GlowBlob(
                size: size.width,
                color: AppTheme.accentPurple.withValues(alpha: 0.09),
                innerColor: AppTheme.accentIndigo.withValues(alpha: 0.14),
              ),
            ),
          ),

          // Blob 3 — smaller pink center-right
          LiquidAnimatedBuilder(
            animation: _c3,
            builder: (context, _) => Positioned(
              top: size.height * 0.4 + sin(_c3.value * pi * 2) * 45,
              right: -40 + cos(_c3.value * pi * 2) * 30,
              child: _GlowBlob(
                size: size.width * 0.55,
                color: AppTheme.accentPink.withValues(alpha: 0.07),
                innerColor: AppTheme.accentPink.withValues(alpha: 0.11),
              ),
            ),
          ),

          // Blob 4 — subtle cyan top-left
          LiquidAnimatedBuilder(
            animation: _c4,
            builder: (context, _) => Positioned(
              top: size.height * 0.15 + cos(_c4.value * pi * 2) * 35,
              left: -50 + sin(_c4.value * pi * 2) * 40,
              child: _GlowBlob(
                size: size.width * 0.65,
                color: AppTheme.accentCyan.withValues(alpha: 0.06),
                innerColor: AppTheme.accentCyan.withValues(alpha: 0.10),
              ),
            ),
          ),

          // Content
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  final double size;
  final Color color;
  final Color innerColor;

  const _GlowBlob({
    required this.size,
    required this.color,
    required this.innerColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            innerColor,
            color,
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}

/// LiquidAnimatedBuilder helper.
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
