import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class AnimatedNavBar extends StatelessWidget {
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  const AnimatedNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });

  static const double _height = 66;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Dark mode: frosted obsidian glass matching GlassCard + neutral smoked pill.
    // Light mode: crisp white bar + dark accent active pill.
    final barColor = isDark ? const Color(0xD6121418) : p.surface;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : Colors.black.withValues(alpha: 0.07);
    final pillColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : p.accent;
    final pillBorder = isDark
        ? Border.all(color: Colors.white.withValues(alpha: 0.14))
        : null;
    final activeFg = isDark ? p.textPrimary : p.onAccent;
    final inactiveFg = p.textMuted;

    final content = LayoutBuilder(
      builder: (context, c) {
        final count = items.length;
        final activeW = (c.maxWidth * 0.38).clamp(110.0, 160.0);
        final inactiveW = (c.maxWidth - activeW) / (count - 1);

        return Row(
          children: [
            for (var i = 0; i < count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                width: i == index ? activeW : inactiveW,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: i == index ? pillColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(_height / 2 - 8),
                  border: i == index ? pillBorder : null,
                ),
                child: _NavItemView(
                  item: items[i],
                  active: i == index,
                  fg: i == index ? activeFg : inactiveFg,
                  onTap: () => onTap(i),
                ),
              ),
          ],
        );
      },
    );

    final innerBar = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: barColor,
        borderRadius: BorderRadius.circular(_height / 2),
        border: Border.all(color: borderColor),
      ),
      child: content,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Container(
        height: _height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_height / 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.08),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_height / 2),
          child: isDark
              ? BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: innerBar,
                )
              : innerBar,
        ),
      ),
    );
  }
}

class _NavItemView extends StatelessWidget {
  final NavItem item;
  final bool active;
  final Color fg;
  final VoidCallback onTap;

  const _NavItemView({
    required this.item,
    required this.active,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(active),
          tween: Tween<double>(begin: active ? 0.84 : 1, end: 1),
          duration: const Duration(milliseconds: 480),
          curve: Curves.elasticOut,
          builder: (context, s, child) =>
              Transform.scale(scale: s, child: child),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.72, end: 1.0)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: Icon(
                      active ? item.activeIcon : item.icon,
                      key: ValueKey<bool>(active),
                      size: 21,
                      color: fg,
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    child: active
                        ? Padding(
                            padding: const EdgeInsets.only(left: 6, right: 4),
                            child: Text(
                              item.label,
                              maxLines: 1,
                              style: TextStyle(
                                color: fg,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}