import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_background.dart';
import 'text_screen.dart';
import 'image_screen.dart';
import 'audio_screen.dart';
import 'video_screen.dart';
import 'history_screen.dart';

/// Home screen with Apple-style floating pill navigation.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _tabSwitchController;
  late Animation<double> _fadeAnimation;

  final List<Widget> _screens = const [
    TextScreen(),
    ImageScreen(),
    AudioScreen(),
    VideoScreen(),
    HistoryScreen(),
  ];

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.text_fields_rounded, label: 'Text',
        activeGradient: [AppTheme.accentBlue, AppTheme.accentIndigo]),
    _NavItem(icon: Icons.image_rounded, label: 'Image',
        activeGradient: [AppTheme.accentPink, AppTheme.accentPurple]),
    _NavItem(icon: Icons.mic_rounded, label: 'Audio',
        activeGradient: [AppTheme.accentCyan, AppTheme.accentBlue]),
    _NavItem(icon: Icons.videocam_rounded, label: 'Video',
        activeGradient: [AppTheme.accentOrange, AppTheme.accentPink]),
    _NavItem(icon: Icons.history_rounded, label: 'History',
        activeGradient: [AppTheme.accentPurple, AppTheme.accentIndigo]),
  ];

  @override
  void initState() {
    super.initState();
    _tabSwitchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _tabSwitchController, curve: Curves.easeOut),
    );
    _tabSwitchController.value = 1.0;
  }

  @override
  void dispose() {
    _tabSwitchController.dispose();
    super.dispose();
  }

  void _onTabTap(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();
    _tabSwitchController.reset();
    setState(() => _currentIndex = index);
    _tabSwitchController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return LiquidBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, bottomPadding > 0 ? 8 : 16),
            child: _buildFloatingNav(),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingNav() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusXL),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(AppTheme.radiusXL),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.40),
                blurRadius: 32,
                spreadRadius: -4,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(_navItems.length, (i) {
              return _buildNavItem(i);
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index) {
    final isActive = index == _currentIndex;
    final item = _navItems[index];

    return GestureDetector(
      onTap: () => _onTabTap(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isActive ? 18 : 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          gradient: isActive
              ? LinearGradient(
                  colors: item.activeGradient
                      .map((c) => c.withValues(alpha: 0.25))
                      .toList(),
                )
              : null,
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          border: isActive
              ? Border.all(
                  color:
                      item.activeGradient.first.withValues(alpha: 0.35),
                  width: 0.8,
                )
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => isActive
                  ? LinearGradient(colors: item.activeGradient)
                      .createShader(bounds)
                  : const LinearGradient(
                      colors: [AppTheme.textMuted, AppTheme.textMuted])
                      .createShader(bounds),
              child: Icon(item.icon, size: 22, color: Colors.white),
            ),
            if (isActive) ...[
              const SizedBox(width: 6),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: item.activeGradient.first,
                ),
                child: Text(item.label),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final List<Color> activeGradient;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.activeGradient,
  });
}

