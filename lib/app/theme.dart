import 'package:flutter/material.dart';

/// AndroiPy 设计系统：深色 IDE + Glassmorphism + 青蓝霓虹强调色
class AppTheme {
  static const primaryCyan = Color(0xFF4CC9F0);
  static const primaryBlue = Color(0xFF4895EF);
  static const bgDeep = Color(0xFF0D1117);
  static const bgPanel = Color(0xFF161B22);
  static const textPrimary = Color(0xFFE6EDF3);
  static const textSecondary = Color(0xFF8B949E);
  static const success = Color(0xFF3FB950);
  static const danger = Color(0xFFF85149);
  static const warning = Color(0xFFD29922);
  static const info = Color(0xFF58A6FF);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryCyan, primaryBlue],
  );

  static ThemeData dark(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: primaryCyan,
        secondary: primaryBlue,
        surface: bgPanel,
        error: danger,
      ),
      scaffoldBackgroundColor: bgDeep,
      fontFamily: 'SourceHanSans',
      textTheme: const TextTheme(
        headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: textPrimary),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textPrimary),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: textPrimary),
        bodySmall: TextStyle(fontSize: 12, color: textSecondary),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bgDeep,
        foregroundColor: textPrimary,
        elevation: 0,
      ),
      dividerColor: Colors.white10,
    );
    return base;
  }

  static ThemeData light(BuildContext context) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: primaryBlue,
        secondary: primaryCyan,
      ),
      fontFamily: 'SourceHanSans',
    );
  }

  /// 玻璃拟态面板装饰
  static BoxDecoration glass({double opacity = 0.06}) {
    return BoxDecoration(
      color: Colors.white.withOpacity(opacity),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withOpacity(0.12)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.35),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  /// 霓虹发光按钮样式
  static BoxDecoration neonButton() {
    return BoxDecoration(
      gradient: gradient,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: primaryCyan.withOpacity(0.45),
          blurRadius: 18,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}
