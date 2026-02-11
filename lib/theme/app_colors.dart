import 'package:flutter/material.dart';

/// App color palette following Contemporary Financial Minimalism
/// Kenyan Trust Palette with M-Pesa green as primary
class AppColors {
  AppColors._(); // Private constructor to prevent instantiation

  // Primary Colors (M-Pesa Green)
  static const Color primary = Color(0xFF00A651); // M-Pesa green
  static const Color primaryLight = Color(0xFF4CAF50);
  static const Color primaryDark = Color(0xFF00701D);

  // Secondary Colors
  static const Color secondary = Color(0xFF2C3E50); // Deep navy
  static const Color secondaryLight = Color(0xFF34495E);

  // Background Colors
  static const Color background = Color(0xFFFAFAFA); // Off-white
  static const Color surface = Color(0xFFFFFFFF); // Pure white
  static const Color surfaceVariant = Color(0xFFF5F5F5);

  // Text Colors
  static const Color textPrimary = Color(0xFF262626); // Near black
  static const Color textSecondary = Color(0xFF737373); // Gray
  static const Color textTertiary = Color(0xFFA3A3A3); // Light gray

  // Semantic Colors
  static const Color success = Color(0xFF10B981); // Green
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color error = Color(0xFFEF4444); // Red
  static const Color info = Color(0xFF3B82F6); // Blue

  // UI Element Colors
  static const Color divider = Color(0xFFE5E5E5);
  static const Color border = Color(0xFFD4D4D4);
  static const Color shadow = Color(0x1A000000); // 10% black

  // Chart Colors
  static const Color chartPrimary = Color(0xFF00A651);
  static const Color chartSecondary = Color(0xFF3B82F6);
  static const Color chartTertiary = Color(0xFFF59E0B);
  static const Color chartQuaternary = Color(0xFFEF4444);

  // Gradient Colors
  static const List<Color> primaryGradient = [
    Color(0xFF00A651),
    Color(0xFF4CAF50),
  ];

  static const List<Color> successGradient = [
    Color(0xFF10B981),
    Color(0xFF059669),
  ];

  // Dark Theme Colors (for future use)
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkTextPrimary = Color(0xFFE5E5E5);
}
