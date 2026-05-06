import 'package:flutter/material.dart';

class PageTitleTab extends StatelessWidget {
  const PageTitleTab({
    Key? key,
    required this.title,
    required this.icon,
  }) : super(key: key);

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    // Keep title for semantics and call-site compatibility, but do not display it.
    final semanticLabel = title;
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final outerBackground = isDarkMode
        ? colors.surface.withValues(alpha: 0.92)
        : colors.surfaceContainerHighest;
    final outerBorder = isDarkMode
        ? colors.outline.withValues(alpha: 0.7)
        : colors.outlineVariant;
    final iconCircle = isDarkMode ? colors.primary : colors.primary;
    final iconColor = isDarkMode ? colors.onPrimary : colors.onPrimary;

    return Center(
      child: Semantics(
        label: semanticLabel,
        child: Container(
          width: 64,
          height: 64,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: outerBackground,
            shape: BoxShape.circle,
            border: Border.all(color: outerBorder, width: 2),
            boxShadow: [
              BoxShadow(
                color: isDarkMode
                    ? const Color(0x22000000)
                    : const Color(0x1F43561A),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconCircle,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
