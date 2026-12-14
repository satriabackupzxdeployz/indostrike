import 'package:flutter/material.dart';

import '../../core/formatters.dart';

class NameAvatar extends StatelessWidget {
  const NameAvatar(
      {super.key, required this.name, required this.colorHex, this.size = 44});

  final String name;
  final String colorHex;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Formatters.colorFromHex(colorHex);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: size * 0.42),
      ),
    );
  }
}
