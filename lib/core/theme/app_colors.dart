import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const bg = Color(0xFF0A1A33);
  static const surface = Color(0xFF12284A);
  static const card = Color(0xFF173560);
  static const teal = Color(0xFF1FB5A8);
  static const blue = Color(0xFF2F6FDE);
  static const orange = Color(0xFFFF9F1C);
  static const danger = Color(0xFFE5484D);
  static const success = Color(0xFF2EB67D);
  static const text = Color(0xFFF2F6FC);
  static const muted = Color(0xFF9DB0CC);

  // Pre-computed translucent colors (works on every Flutter version).
  static const surfaceGlass = Color(0xEB12284A);
  static const orangeSoft = Color(0x59FF9F1C);
  static const tealSoft = Color(0x261FB5A8);
  static const dangerSoft = Color(0x26E5484D);
  static const border = Color(0x1AFFFFFF);

  static const gradient = LinearGradient(
    colors: [teal, blue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
