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

    // Dark mode: navbar surface par, active tab halka gray.
    // Light mode: pehle jaisa solid bar.
    final barColor = isDark ? p.surfaceHigh : p.accent;
    final pillColor = isDark ? const Color(0xFF2E333C) : p.onAccent;
    final activeFg = isDark ? p.textPrimary : p.accent;
    final inactiveFg =
    isDark ? p.textMuted : p.onAccent.withValues(alpha: 0.55);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Container(
        height: _height,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: barColor,
          borderRadius: BorderRadius.circular(_height / 2),
          boxShadow: isDark
              ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ]
              : null,
        ),
        child: LayoutBuilder(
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
          tween: Tween<double>(begin: active ? 0.86 : 1, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.elasticOut,
          builder: (context, s, child) =>
              Transform.scale(scale: s, child: child),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    active ? item.activeIcon : item.icon,
                    size: 22,
                    color: fg,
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