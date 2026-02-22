import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

/// Apple visionOS-style animated splash / launch screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _ringController;
  late AnimationController _textController;
  late AnimationController _exitController;
  late AnimationController _particleController;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _ringScale;
  late Animation<double> _ringOpacity;
  late Animation<double> _textOpacity;
  late Animation<double> _textSlide;
  late Animation<double> _exitOpacity;
  late Animation<double> _exitScale;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    // Logo animations
    _logoScale = CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    // Ring pulse animation
    _ringScale = Tween<double>(begin: 0.6, end: 1.8).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOut),
    );
    _ringOpacity = Tween<double>(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOut),
    );

    // Text animations
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOut),
    );
    _textSlide = Tween<double>(begin: 20.0, end: 0.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOut),
    );

    // Exit animations
    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInCubic),
    );
    _exitScale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInCubic),
    );

    _runSequence();
  }

  Future<void> _runSequence() async {
    await Future.delayed(const Duration(milliseconds: 200));

    // Logo appears
    _logoController.forward();
    await Future.delayed(const Duration(milliseconds: 400));

    // Rings pulse
    _ringController.forward();
    await Future.delayed(const Duration(milliseconds: 300));

    // Text appears
    _textController.forward();
    await Future.delayed(const Duration(milliseconds: 1600));

    // Ring pulses again
    _ringController.reset();
    _ringController.forward();
    await Future.delayed(const Duration(milliseconds: 900));

    // Exit animation
    _exitController.forward();
    await Future.delayed(const Duration(milliseconds: 600));

    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => const HomeScreen(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _ringController.dispose();
    _textController.dispose();
    _exitController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnimatedBuilder(
      animation: _exitController,
      builder: (context, child) => Opacity(
        opacity: _exitOpacity.value,
        child: Transform.scale(
          scale: _exitScale.value,
          child: child,
        ),
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.2,
              colors: [
                Color(0xFF0D0D30),
                Color(0xFF070710),
                Color(0xFF04040F),
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Ambient glow
              Positioned(
                top: size.height * 0.25,
                child: Container(
                  width: 360,
                  height: 360,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.accentBlue.withValues(alpha: 0.12),
                        AppTheme.accentPurple.withValues(alpha: 0.06),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Floating particles
              AnimatedBuilder(
                animation: _particleController,
                builder: (context, _) {
                  return _buildParticles(size);
                },
              ),

              // Pulsing rings
              AnimatedBuilder(
                animation: _ringController,
                builder: (context, _) {
                  return Transform.scale(
                    scale: _ringScale.value,
                    child: Opacity(
                      opacity: _ringOpacity.value.clamp(0.0, 1.0),
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.accentBlue.withValues(alpha: 0.6),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Second ring (delayed)
              AnimatedBuilder(
                animation: _ringController,
                builder: (context, _) {
                  final t = (_ringController.value - 0.2).clamp(0.0, 0.8) / 0.8;
                  final scale = Curves.easeOut.transform(t);
                  return Transform.scale(
                    scale: 0.6 + scale * 1.2,
                    child: Opacity(
                      opacity: (0.5 - t * 0.5).clamp(0.0, 1.0),
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.accentPurple.withValues(alpha: 0.5),
                            width: 1.0,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Logo & Icon
              AnimatedBuilder(
                animation: _logoController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _logoScale.value,
                    child: Opacity(
                      opacity: _logoOpacity.value,
                      child: child,
                    ),
                  );
                },
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF1A8CFF),
                        Color(0xFF9B40F8),
                        Color(0xFFFF5FC4),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.accentBlue.withValues(alpha: 0.45),
                        blurRadius: 40,
                        spreadRadius: -5,
                      ),
                      BoxShadow(
                        color: AppTheme.accentPurple.withValues(alpha: 0.25),
                        blurRadius: 60,
                        spreadRadius: -10,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.translate_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
              ),

              // Title & subtitle
              Positioned(
                bottom: size.height * 0.28,
                child: AnimatedBuilder(
                  animation: _textController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _textOpacity.value,
                      child: Transform.translate(
                        offset: Offset(0, _textSlide.value),
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) =>
                            AppTheme.accentGradient.createShader(bounds),
                        child: const Text(
                          'MultiModel X',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Translate Everything',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Loading dots at bottom
              Positioned(
                bottom: size.height * 0.1,
                child: AnimatedBuilder(
                  animation: _textController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _textOpacity.value,
                      child: child,
                    );
                  },
                  child: _LoadingDots(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildParticles(Size size) {
    final t = _particleController.value;

    return SizedBox(
      width: size.width,
      height: size.height,
      child: CustomPaint(
        painter: _ParticlesPainter(t: t, seed: 42, count: 18),
      ),
    );
  }
}

// ─── Bouncing dots loading indicator ─────────────────────────────────
class _LoadingDots extends StatefulWidget {
  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      3,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      ),
    );
    _anims = _controllers
        .map((c) => Tween<double>(begin: 0.0, end: -10.0).animate(
              CurvedAnimation(parent: c, curve: Curves.easeInOut),
            ))
        .toList();

    for (int i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 160), () {
        if (mounted) _controllers[i].repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = [
      AppTheme.accentBlue,
      AppTheme.accentPurple,
      AppTheme.accentCyan,
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _anims[i],
          builder: (_, _) => Transform.translate(
            offset: Offset(0, _anims[i].value),
            child: Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors[i],
                boxShadow: [
                  BoxShadow(
                    color: colors[i].withValues(alpha: 0.6),
                    blurRadius: 8,
                    spreadRadius: -1,
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ─── Particle painter ─────────────────────────────────────────────────
class _ParticlesPainter extends CustomPainter {
  final double t;
  final int seed;
  final int count;

  _ParticlesPainter({required this.t, required this.seed, required this.count});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(seed);
    final colors = [
      AppTheme.accentBlue,
      AppTheme.accentPurple,
      AppTheme.accentCyan,
      AppTheme.accentPink,
    ];

    for (int i = 0; i < count; i++) {
      final baseX = rng.nextDouble() * size.width;
      final baseY = rng.nextDouble() * size.height;
      final speed = 0.3 + rng.nextDouble() * 0.7;
      final radius = 1.0 + rng.nextDouble() * 2.5;
      final colorIdx = rng.nextInt(colors.length);
      final phase = rng.nextDouble() * 2 * pi;

      final x = baseX + sin((t * 2 * pi * speed) + phase) * 12;
      final y = baseY + cos((t * 2 * pi * speed * 0.7) + phase) * 8;
      final alpha = (sin((t * 2 * pi * speed) + phase) * 0.5 + 0.5) * 0.5;

      final paint = Paint()
        ..color = colors[colorIdx].withValues(alpha: alpha)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_ParticlesPainter old) => old.t != t;
}
