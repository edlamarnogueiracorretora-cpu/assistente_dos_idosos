import 'package:flutter/material.dart';

/// Design tokens — cores do app
abstract class AppColors {
  // Primária
  static const primary      = Color(0xFF1B6CA8);
  static const primaryDark  = Color(0xFF0D4A7A);
  static const primaryLight = Color(0xFFE8F4FD);

  // Semânticas
  static const success      = Color(0xFF2E7D32);
  static const successLight = Color(0xFFF1F8E9);
  static const error        = Color(0xFFC62828);
  static const errorLight   = Color(0xFFFFEBEE);
  static const warning      = Color(0xFFE65100);
  static const warningLight = Color(0xFFFFF3E0);
  static const info         = Color(0xFF1565C0);
  static const infoLight    = Color(0xFFE3F2FD);

  // Categorias de rotina
  static const catFood      = Color(0xFFE65100);
  static const catFoodBg    = Color(0xFFFFF8E1);
  static const catMedicine  = Color(0xFF6A1B9A);
  static const catMedicineBg= Color(0xFFF3E5F5);
  static const catExercise  = Color(0xFF2E7D32);
  static const catExerciseBg= Color(0xFFF1F8E9);
  static const catSleep     = Color(0xFF4527A0);
  static const catSleepBg   = Color(0xFFEDE7F6);
  static const catWater     = Color(0xFF1565C0);
  static const catWaterBg   = Color(0xFFE3F2FD);
  static const teal         = Color(0xFF00695C);

  // Neutras (light)
  static const background   = Color(0xFFF5F7FA);
  static const surface      = Color(0xFFFFFFFF);
  static const textPrimary  = Color(0xFF1A1A1A);
  static const textSecondary= Color(0xFF6B7280);
  static const border       = Color(0xFFE5E7EB);

  // Neutras (dark)
  static const backgroundDark  = Color(0xFF121212);
  static const surfaceDark     = Color(0xFF1E1E1E);
  static const textPrimaryDark = Color(0xFFF5F5F5);
  static const borderDark      = Color(0xFF2E2E2E);
}
