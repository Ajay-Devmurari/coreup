import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/animated_nav_bar.dart';
import '../../data/exercise_repository.dart';
import '../../data/settings_store.dart';
import '../home/home_screen.dart';
import '../tabs/progress_tab.dart';
import '../tabs/settings_tab.dart';
import '../tabs/workout_tab.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _prevIndex = 0;

  @override
  void initState() {
    super.initState();
    ExerciseRepository.preload();
  }

  static const double _maxContentWidth = 480;

  static const List<NavItem> _items = [
    NavItem(
      icon: IconsaxPlusLinear.home_2,
      activeIcon: IconsaxPlusBold.home_2,
      label: 'Home',
    ),
    NavItem(
      icon: IconsaxPlusLinear.weight,
      activeIcon: IconsaxPlusBold.weight,
      label: 'Workout',
    ),
    NavItem(
      icon: IconsaxPlusLinear.chart_2,
      activeIcon: IconsaxPlusBold.chart_2,
      label: 'Progress',
    ),
    NavItem(
      icon: IconsaxPlusLinear.setting_2,
      activeIcon: IconsaxPlusBold.setting_2,
      label: 'Settings',
    ),
  ];

  Widget _page() {
    switch (_index) {
      case 0:
        return const HomeScreen();
      case 1:
        return const WorkoutTab();
      case 2:
        return const ProgressTab();
      default:
        return const SettingsTab();
    }
  }

  void _select(int i) {
    if (i == _index) return;
    SettingsStore.hapticSelection();
    setState(() {
      _prevIndex = _index;
      _index = i;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: SizedBox.expand(
            child: Stack(
              children: [
                const Positioned(
                  left: -90,
                  top: 60,
                  child: _GlowOrb(size: 280, alpha: 0.16),
                ),
                const Positioned(
                  right: -80,
                  bottom: -60,
                  child: _GlowOrb(size: 260, alpha: 0.18),
                ),
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) {
                      final isIncoming = child.key == ValueKey(_index);
                      final dir = _index >= _prevIndex ? 1.0 : -1.0;
                      final offsetX = isIncoming ? 0.05 * dir : -0.05 * dir;
                      final slide = Tween<Offset>(
                        begin: Offset(offsetX, 0),
                        end: Offset.zero,
                      ).animate(anim);
                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(position: slide, child: child),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey(_index),
                      child: _page(),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(
                    top: false,
                    child: AnimatedNavBar(
                      items: _items,
                      index: _index,
                      onTap: _select,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final double alpha;

  const _GlowOrb({required this.size, required this.alpha});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Light mode mein halka cool-slate studio depth dikhe isliye thoda rich alpha.
    final effectiveAlpha = isDark ? alpha : (alpha * 1.45).clamp(0.0, 0.34);

    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              p.orb.withValues(alpha: effectiveAlpha),
              p.orb.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}