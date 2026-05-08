import 'package:flutter/material.dart';

class AppColors {
  // Primary palette
  static const Color primary = Color(0xFF6C63FF);
  static const Color primaryDark = Color(0xFF4B44CC);
  static const Color primaryLight = Color(0xFF9D97FF);
  static const Color accent = Color(0xFF00D4AA);

  // Background
  static const Color background = Color(0xFF0F0E1A);
  static const Color surface = Color(0xFF1A1928);
  static const Color surfaceVariant = Color(0xFF252438);
  static const Color card = Color(0xFF1E1D2E);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0AEC8);
  static const Color textTertiary = Color(0xFF6B6882);

  // Transaction types
  static const Color expense = Color(0xFFFF6B6B);
  static const Color income = Color(0xFF4ECDC4);
  static const Color transfer = Color(0xFFFFD166);

  // Category colors
  static const List<Color> categoryColors = [
    Color(0xFFFF6B6B),
    Color(0xFF4ECDC4),
    Color(0xFFFFD166),
    Color(0xFF6C63FF),
    Color(0xFFFF9F43),
    Color(0xFF54A0FF),
    Color(0xFF5F27CD),
    Color(0xFF00D2D3),
    Color(0xFFFF9FF3),
    Color(0xFF48DBFB),
    Color(0xFFFF6348),
    Color(0xFF1DD1A1),
  ];

  // Divider & border
  static const Color divider = Color(0xFF2E2C42);
  static const Color border = Color(0xFF3A3850);

  // Status
  static const Color success = Color(0xFF1DD1A1);
  static const Color warning = Color(0xFFFFD166);
  static const Color error = Color(0xFFFF6B6B);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF4B44CC)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF252438), Color(0xFF1A1928)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient incomeGradient = LinearGradient(
    colors: [Color(0xFF4ECDC4), Color(0xFF26A69A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient expenseGradient = LinearGradient(
    colors: [Color(0xFFFF6B6B), Color(0xFFEE5A24)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
