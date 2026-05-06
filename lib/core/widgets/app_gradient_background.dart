import 'package:flutter/material.dart';

class AppGradientBackground extends StatelessWidget {
  const AppGradientBackground({
    Key? key,
    required this.child,
  }) : super(key: key);

  final Widget child;

  static const gradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFF7FAF7),
      Color(0xFFEDF3EF),
      Color(0xFFD8E3DD),
      Color(0xFFC6D4CF),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: gradient,
      ),
      child: child,
    );
  }
}
