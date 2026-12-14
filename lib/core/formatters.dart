import 'package:flutter/material.dart';

class Formatters {
  const Formatters._();

  static String cleanName(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String uniqueName(String name, Iterable<String> taken) {
    final normalized = taken.map((e) => e.toLowerCase()).toSet();
    if (!normalized.contains(name.toLowerCase())) return name;
    var suffix = 2;
    while (true) {
      final candidate = '${_trimForSuffix(name, suffix)}_$suffix';
      if (!normalized.contains(candidate.toLowerCase())) return candidate;
      suffix++;
    }
  }

  static String _trimForSuffix(String name, int suffix) {
    final tail = '_$suffix';
    const limit = 12;
    if (name.length + tail.length <= limit) return name;
    return name.substring(0, limit - tail.length);
  }

  static String seconds(double value) => '${value.toStringAsFixed(1)} dtk';

  static String clock(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  static Color colorFromHex(String hex,
      {Color fallback = const Color(0xFFD62828)}) {
    final cleaned = hex.replaceAll('#', '').trim();
    final value = int.tryParse('FF$cleaned', radix: 16);
    return value == null ? fallback : Color(value);
  }

  static String hexFromColor(Color color) => color
      .toARGB32()
      .toRadixString(16)
      .padLeft(8, '0')
      .substring(2)
      .toUpperCase();

  static String weaponLabel(String id) => id
      .split('_')
      .map((word) =>
          word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}
