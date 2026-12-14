import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static const Color merah = Color(0xFFD62828);
  static const Color merahTua = Color(0xFF9B111E);
  static const Color putih = Color(0xFFFFFDF7);
  static const Color hitam = Color(0xFF1C1B1A);
  static const Color kuning = Color(0xFFFFC93C);
  static const Color hijau = Color(0xFF2DC653);

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: merah, brightness: Brightness.light),
        scaffoldBackgroundColor: putih,
        fontFamily: 'Roboto',
        textTheme: const TextTheme(
          headlineLarge: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -1),
          headlineMedium: TextStyle(fontWeight: FontWeight.w900),
          titleLarge: TextStyle(fontWeight: FontWeight.w800),
          titleMedium: TextStyle(fontWeight: FontWeight.w800),
          bodyMedium: TextStyle(fontWeight: FontWeight.w600),
          labelLarge: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: merah,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(58),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: merah, width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: merahTua, width: 3),
          ),
        ),
      );
}

class IndonesianFlagPainter extends CustomPainter {
  const IndonesianFlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppTheme.merah;
    canvas.drawRect(Offset.zero & Size(size.width, size.height / 2), paint);
    paint.color = Colors.white;
    canvas.drawRect(Offset(0, size.height / 2) & Size(size.width, size.height / 2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
