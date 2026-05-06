import 'package:flutter/material.dart';

class HeroPageTitle extends StatelessWidget {
  const HeroPageTitle({
    super.key,
    required this.lineOne,
    required this.lineTwoPrefix,
    required this.highlightWord,
  });

  final String lineOne;
  final String lineTwoPrefix;
  final String highlightWord;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final headline = Theme.of(context).textTheme.headlineSmall;

    return Align(
      alignment: Alignment.centerLeft,
      child: RichText(
        text: TextSpan(
          style: headline?.copyWith(
            color: colors.onSurface,
            fontSize: 34,
            height: 1.15,
            fontWeight: FontWeight.w400,
          ),
          children: [
            TextSpan(text: '$lineOne\n'),
            TextSpan(text: '$lineTwoPrefix '),
            TextSpan(
              text: highlightWord,
              style: headline?.copyWith(
                color: colors.primary,
                fontSize: 34,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
