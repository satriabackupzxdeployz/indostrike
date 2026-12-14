import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class RedWhiteButton extends StatelessWidget {
  const RedWhiteButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.secondary = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final foreground = secondary ? AppTheme.merah : Colors.white;
    final background = secondary ? Colors.white : AppTheme.merah;
    return SizedBox(
      width: compact ? null : double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: onPressed == null ? Colors.grey.shade400 : background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: secondary ? AppTheme.merah : Colors.transparent, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 0, offset: Offset(0, 4))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: compact ? 12 : 17),
              child: Row(
                mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[Icon(icon, color: foreground, size: 22), const SizedBox(width: 10)],
                  Text(
                    label,
                    style: TextStyle(fontSize: compact ? 14 : 18, fontWeight: FontWeight.w900, color: foreground),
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

class FlagHeader extends StatelessWidget {
  const FlagHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 44, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [AppTheme.merahTua, AppTheme.merah], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🇮🇩', style: TextStyle(fontSize: 30)),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white, height: 1.05)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFFFE8E8))),
          ],
        ],
      ),
    );
  }
}
