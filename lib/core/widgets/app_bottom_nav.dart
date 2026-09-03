import 'dart:ui';

import 'package:flutter/material.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    Key? key,
    required this.currentIndex,
    required this.onTap,
    required this.onAddTap,
    this.isMoreOpen = false,
  }) : super(key: key);

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onAddTap;
  final bool isMoreOpen;

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final shellColor = const Color(0xFF3D5308).withValues(
      alpha: isDarkMode ? 0.94 : 0.98,
    );

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              color: shellColor,
              border: Border.all(
                color: isDarkMode
                    ? const Color(0xFFDDE5CA).withValues(alpha: 0.28)
                    : const Color(0xFFF9FBF2).withValues(alpha: 0.16),
              ),
              boxShadow: [
                BoxShadow(
                  color: isDarkMode
                      ? const Color(0x30000000)
                      : const Color(0x3A405018),
                  blurRadius: 24,
                  offset: const Offset(0, 14),
                ),
                BoxShadow(
                  color: isDarkMode
                      ? const Color(0x1FFFFFFF)
                      : const Color(0x20F9FBF2),
                  blurRadius: 2,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: _NavGroup(
                      children: [
                        _NavItemData(
                          icon: Icons.restaurant_menu_rounded,
                          label: 'Log',
                          isSelected: currentIndex == 0,
                          useLightShellStyle: true,
                          onTap: () => onTap(0),
                        ),
                        _NavItemData(
                          icon: Icons.directions_walk_rounded,
                          label: 'Steps',
                          isSelected: currentIndex == 1,
                          useLightShellStyle: true,
                          onTap: () => onTap(1),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _CenterAddButton(
                      onTap: onAddTap,
                      useLightShellStyle: true,
                    ),
                  ),
                  Expanded(
                    child: _NavGroup(
                      children: [
                        _NavItemData(
                          icon: Icons.people_alt_outlined,
                          label: 'Social',
                          isSelected: currentIndex == 3,
                          useLightShellStyle: true,
                          onTap: () => onTap(3),
                        ),
                        _NavItemData(
                          icon: Icons.keyboard_arrow_up_rounded,
                          label: 'More',
                          isSelected: currentIndex == 4,
                          useLightShellStyle: true,
                          rotationTurns: isMoreOpen ? 0.5 : 0,
                          onTap: () => onTap(4),
                        ),
                      ],
                    ),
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

class _NavGroup extends StatelessWidget {
  const _NavGroup({required this.children});

  final List<_NavItemData> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: children
          .map(
            (item) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _NavItem(item: item),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.useLightShellStyle,
    required this.onTap,
    this.rotationTurns = 0,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final bool useLightShellStyle;
  final VoidCallback onTap;
  final double rotationTurns;
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.item});

  final _NavItemData item;

  @override
  Widget build(BuildContext context) {
    final selectedForeground = item.useLightShellStyle
        ? const Color(0xFFF9FBF2)
        : const Color(0xFF34410F);
    final unselectedForeground = item.useLightShellStyle
        ? const Color(0xFFD9E2C0)
        : const Color(0xFF728059);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.transparent,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: item.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedRotation(
                  turns: item.rotationTurns,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    item.icon,
                    size: 20,
                    color: item.isSelected
                        ? selectedForeground
                        : unselectedForeground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        item.isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: item.isSelected
                        ? selectedForeground
                        : unselectedForeground,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: 18,
                  height: 2.5,
                  decoration: BoxDecoration(
                    color: item.isSelected
                        ? const Color(0xFFF0F4E2)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(99),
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

class _CenterAddButton extends StatelessWidget {
  const _CenterAddButton({
    required this.onTap,
    required this.useLightShellStyle,
  });

  final VoidCallback onTap;
  final bool useLightShellStyle;

  @override
  Widget build(BuildContext context) {
    final gradient = useLightShellStyle
        ? const [
            Color(0xFFF8FAF1),
            Color(0xFFE6EDD3),
          ]
        : const [
            Color(0xFF3D5308),
            Color(0xFF3D5308),
          ];
    final borderColor =
        useLightShellStyle ? const Color(0xFFF8FAF1) : const Color(0xFF3D5308);
    final shadows = useLightShellStyle
        ? const [
            BoxShadow(
              color: Color(0x22344712),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ]
        : const [
            BoxShadow(
              color: Color(0x55344712),
              blurRadius: 14,
              offset: Offset(0, 8),
            ),
            BoxShadow(
              color: Color(0x20F9FBF2),
              blurRadius: 1,
              offset: Offset(0, -1),
            ),
          ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Ink(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: gradient,
            ),
            border: Border.all(
              color: borderColor,
            ),
            boxShadow: shadows,
          ),
          child: Icon(
            Icons.add_rounded,
            color: useLightShellStyle
                ? const Color(0xFF3D5308)
                : const Color(0xFFF8FAF1),
            size: 28,
          ),
        ),
      ),
    );
  }
}
