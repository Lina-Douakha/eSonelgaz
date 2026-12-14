import 'package:flutter/material.dart';

class AppColors {
  // Couleurs principales Sonelgaz
  static const Color primary = Color(0xFFFF9D00);      // Orange vif
  static const Color secondary = Color(0xFF0066CC);    // Bleu électrique
  static const Color accent = Color(0xFF00D47E);       // Vert accent
  
  // Couleurs neutres
  static const Color white = Color(0xFFFFFFFF);
  static const Color lightGrey = Color(0xFFF5F5F5);
  static const Color mediumGrey = Color(0xFFE0E0E0);
  static const Color darkGrey = Color(0xFF333333);
  static const Color textGrey = Color(0xFF666666);
  
  // Couleurs de statut
  static const Color success = Color(0xFF00D47E);
  static const Color error = Color(0xFFE74C3C);
  static const Color warning = Color(0xFFF39C12);
  static const Color info = Color(0xFF3498DB);
  
  // Gradient
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF9D00), Color(0xFFFF7700)],
  );
  
  static const LinearGradient secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0066CC), Color(0xFF004399)],
  );
}