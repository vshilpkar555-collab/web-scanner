import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GlassmorphicAppBar extends StatelessWidget {
  final String title;
  final List<Widget>? actions;

  const GlassmorphicAppBar({super.key, required this.title, this.actions});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.darkSurface.withOpacity(0.8),
            border: const Border(
              bottom: BorderSide(color: AppTheme.darkBorder, width: 1),
            ),
          ),
          child: Row(children: [
            Expanded(child: Text(title,
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700))),
            if (actions != null) ...actions!,
          ]),
        ),
      ),
    );
  }
}
