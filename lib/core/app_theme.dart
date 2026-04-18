import 'package:flutter/material.dart';

/// Theme configuration for DonorLink app
/// Set [useBloodTheme] to true for the new blood-themed design
/// Set to false to revert to the original theme
class AppTheme {
  // Toggle this to switch between themes
  static const bool useBloodTheme = true;
  
  // Current theme colors
  static Color get primaryColor => useBloodTheme ? _bloodTheme.primaryColor : _originalTheme.primaryColor;
  static Color get secondaryColor => useBloodTheme ? _bloodTheme.secondaryColor : _originalTheme.secondaryColor;
  static Color get accentColor => useBloodTheme ? _bloodTheme.accentColor : _originalTheme.accentColor;
  static Color get backgroundColor => useBloodTheme ? _bloodTheme.backgroundColor : _originalTheme.backgroundColor;
  static Color get cardColor => useBloodTheme ? _bloodTheme.cardColor : _originalTheme.cardColor;
  static Color get surfaceColor => useBloodTheme ? _bloodTheme.surfaceColor : _originalTheme.surfaceColor;
  static Color get errorColor => useBloodTheme ? _bloodTheme.errorColor : _originalTheme.errorColor;
  static Color get successColor => useBloodTheme ? _bloodTheme.successColor : _originalTheme.successColor;
  static Color get warningColor => useBloodTheme ? _bloodTheme.warningColor : _originalTheme.warningColor;
  static Color get textPrimaryColor => useBloodTheme ? _bloodTheme.textPrimaryColor : _originalTheme.textPrimaryColor;
  static Color get textSecondaryColor => useBloodTheme ? _bloodTheme.textSecondaryColor : _originalTheme.textSecondaryColor;
  
  // Original theme
  static const _originalTheme = _ThemeColors(
    primaryColor: Color(0xFFE53935), // Blood red
    secondaryColor: Color(0xFF1976D2), // Blue
    accentColor: Color(0xFF4CAF50), // Green
    backgroundColor: Color(0xFFF5F5F5), // Light grey
    cardColor: Colors.white,
    surfaceColor: Colors.white,
    errorColor: Color(0xFFE53935),
    successColor: Color(0xFF4CAF50),
    warningColor: Color(0xFFFF9800),
    textPrimaryColor: Colors.black87,
    textSecondaryColor: Colors.black54,
  );
  
  // New blood-themed design
  static const _bloodTheme = _ThemeColors(
    primaryColor: Color(0xFFC62828), // Deep blood red
    secondaryColor: Color(0xFF8B0000), // Dark red
    accentColor: Color(0xFFFF6B6B), // Light coral red
    backgroundColor: Color(0xFFFFF5F5), // Light rose/cream
    cardColor: Color(0xFFFFFFFF), // Pure white
    surfaceColor: Color(0xFFFFF0F0), // Very light pink
    errorColor: Color(0xFFB71C1C), // Dark red for errors
    successColor: Color(0xFF2E7D32), // Medical green
    warningColor: Color(0xFFEF6C00), // Warm orange
    textPrimaryColor: Color(0xFF1A1A1A), // Almost black
    textSecondaryColor: Color(0xFF666666), // Medium grey
  );
}

class _ThemeColors {
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final Color backgroundColor;
  final Color cardColor;
  final Color surfaceColor;
  final Color errorColor;
  final Color successColor;
  final Color warningColor;
  final Color textPrimaryColor;
  final Color textSecondaryColor;
  
  const _ThemeColors({
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.backgroundColor,
    required this.cardColor,
    required this.surfaceColor,
    required this.errorColor,
    required this.successColor,
    required this.warningColor,
    required this.textPrimaryColor,
    required this.textSecondaryColor,
  });
}
