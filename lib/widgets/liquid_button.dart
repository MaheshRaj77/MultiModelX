import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'liquid_background.dart' show LiquidAnimatedBuilder;

/// Apple-style pill button with gradient fill, glow, and haptic press.
class LiquidButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final LinearGradient? gradient;
  final double height;
  final Color? glowColor;

  const LiquidButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.gradient,
    this.height = 54,
    this.glowColor,
  });

  @override
  State<LiquidButton> createState() => _LiquidButtonState();
}

class _LiquidButtonState extends State<LiquidButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradient = widget.gradient ?? AppTheme.buttonGradient;

    final glow = widget.glowColor ?? AppTheme.accentBlue;
    final isEnabled = widget.onPressed != null && !widget.isLoading;

    return LiquidAnimatedBuilder(
      animation: _scaleAnim,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnim.value,
        child: child,
      ),
      child: GestureDetector(
        onTapDown: (_) {
          HapticFeedback.lightImpact();
          _controller.forward();
        },
        onTapUp: (_) {
          _controller.reverse();
          if (isEnabled) widget.onPressed?.call();
        },
        onTapCancel: () => _controller.reverse(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 0, sigmaY: 0),
            child: Container(
              height: widget.height,
              decoration: BoxDecoration(
                gradient: isEnabled ? gradient : null,
                color: isEnabled ? null : Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                border: Border.all(
                  color: isEnabled
                      ? Colors.white.withValues(alpha: 0.25)
                      : Colors.white.withValues(alpha: 0.08),
                  width: 0.8,
                ),
                boxShadow: isEnabled
                    ? [
                        BoxShadow(
                          color: glow.withValues(alpha: 0.35),
                          blurRadius: 22,
                          spreadRadius: -4,
                          offset: const Offset(0, 6),
                        ),
                        BoxShadow(
                          color: glow.withValues(alpha: 0.15),
                          blurRadius: 40,
                          spreadRadius: -8,
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: widget.isLoading
                    ? _AppleLoader(color: Colors.white)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.icon != null) ...[
                            Icon(widget.icon,
                                color: isEnabled
                                    ? Colors.white
                                    : AppTheme.textMuted,
                                size: 20),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            widget.label,
                            style: TextStyle(
                              color: isEnabled
                                  ? Colors.white
                                  : AppTheme.textMuted,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact Apple-style loading spinner.
class _AppleLoader extends StatefulWidget {
  final Color color;
  const _AppleLoader({required this.color});

  @override
  State<_AppleLoader> createState() => _AppleLoaderState();
}

class _AppleLoaderState extends State<_AppleLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) => CircularProgressIndicator(
          value: null,
          strokeWidth: 2.2,
          color: widget.color,
        ),
      ),
    );
  }
}

