import 'package:flutter/material.dart';

abstract final class FluentMotion {
  static const navigation = Duration(milliseconds: 220);
  static const retreat = Duration(milliseconds: 160);
  static const panel = Duration(milliseconds: 200);
  static const content = Duration(milliseconds: 170);
  static const enterCurve = Curves.easeOutCubic;

  static Duration durationOf(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  static Widget reveal(
    Animation<double> progress,
    Widget child, {
    double verticalOffset = 0.014,
  }) {
    return FadeTransition(
      opacity: progress,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, verticalOffset),
          end: Offset.zero,
        ).animate(progress),
        child: child,
      ),
    );
  }
}
