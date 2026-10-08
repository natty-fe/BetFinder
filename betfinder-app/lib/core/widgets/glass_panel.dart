import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class GlassPanel extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Border? border;
  final List<BoxShadow>? boxShadow;
  final Clip clipBehavior;

  const GlassPanel({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.constraints,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppRadius.m,
    this.color,
    this.border,
    this.boxShadow,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    final panelColor = color ?? context.colors.glassBg;
    final panelBorder = border ?? Border.all(color: context.colors.glassBorder);
    final panelShadow = boxShadow ??
        [
          BoxShadow(
            color: context.colors.shadow,
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: clipBehavior,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: context.colors.glassBlur,
          sigmaY: context.colors.glassBlur,
        ),
        child: Container(
          width: width,
          height: height,
          constraints: constraints,
          padding: padding,
          decoration: BoxDecoration(
            color: panelColor,
            borderRadius: BorderRadius.circular(radius),
            border: panelBorder,
            boxShadow: panelShadow,
          ),
          child: child,
        ),
      ),
    );
  }
}
