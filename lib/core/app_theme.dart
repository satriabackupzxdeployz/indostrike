import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static const Color merah = Color(0xFFD62828);
  static const Color merahTua = Color(0xFF9B111E);
  static const Color putih = Color(0xFFFAF6EC);
  static const Color hitam = Color(0xFF211F1C);
  static const Color kuning = Color(0xFFFFC93C);
  static const Color hijau = Color(0xFF2DC653);
  static const Color biru = Color(0xFF2F6DB5);
  static const Color abu = Color(0xFFE8E1D4);

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
            seedColor: merah, brightness: Brightness.light),
        scaffoldBackgroundColor: putih,
        fontFamily: 'Roboto',
        textTheme: const TextTheme(
          headlineLarge:
              TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.8),
          headlineMedium:
              TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5),
          titleLarge:
              TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
          titleMedium: TextStyle(fontWeight: FontWeight.w800),
          bodyMedium: TextStyle(fontWeight: FontWeight.w600, height: 1.35),
          bodySmall: TextStyle(fontWeight: FontWeight.w600),
          labelLarge: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5),
            side: const BorderSide(color: hitam, width: 1.4),
          ),
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          side: const BorderSide(color: hitam, width: 1.2),
          labelStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: merah,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(52),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: hitam, width: 1.8),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: merahTua, width: 2.4),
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
    canvas.drawRect(
        Offset(0, size.height / 2) & Size(size.width, size.height / 2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
