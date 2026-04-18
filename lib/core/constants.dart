import 'package:flutter/material.dart';
import 'app_theme.dart';

class AppConstants {
  // Colors - Now using AppTheme
  // To change theme: Go to app_theme.dart and set useBloodTheme to true/false
  // Note: These are getters, not const. Remove 'const' keyword when using in const contexts
  static Color get primaryColor => AppTheme.primaryColor;
  static Color get secondaryColor => AppTheme.secondaryColor;
  static Color get accentColor => AppTheme.accentColor;
  static Color get backgroundColor => AppTheme.backgroundColor;
  static Color get cardColor => AppTheme.cardColor;
  static Color get surfaceColor => AppTheme.surfaceColor;
  static Color get errorColor => AppTheme.errorColor;
  static Color get successColor => AppTheme.successColor;
  static Color get warningColor => AppTheme.warningColor;
  static Color get textPrimaryColor => AppTheme.textPrimaryColor;
  static Color get textSecondaryColor => AppTheme.textSecondaryColor;
  
  // Text Styles - Using system default fonts with theme colors
  // Note: These are getters, not const. Remove 'const' keyword when using
  static TextStyle get headingStyle => TextStyle(
    fontSize: 24.0,
    fontWeight: FontWeight.bold,
    color: textPrimaryColor,
    fontFamily: null, // Use system default font
  );
  
  static TextStyle get subheadingStyle => TextStyle(
    fontSize: 18.0,
    fontWeight: FontWeight.w600,
    color: textPrimaryColor,
    fontFamily: null, // Use system default font
  );
  
  static TextStyle get bodyStyle => TextStyle(
    fontSize: 16.0,
    color: textPrimaryColor,
    fontFamily: null, // Use system default font
  );
  
  static TextStyle get sectionHeadingStyle => TextStyle(
    fontSize: 20.0,
    fontWeight: FontWeight.bold,
    color: textPrimaryColor,
    fontFamily: null, // Use system default font
  );
  
  // Padding
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  
  // Border Radius
  static const double borderRadiusSmall = 4.0;
  static const double borderRadiusMedium = 8.0;
  static const double borderRadiusLarge = 16.0;
  
  // API Endpoints (to be replaced with actual endpoints)
  static const String baseUrl = 'https://api.donorlink.com';
  
  // Shared Preferences Keys
  static const String tokenKey = 'auth_token';
  static const String userIdKey = 'user_id';
  static const String userRoleKey = 'user_role';
  
  // Blood Types
  static const List<String> bloodTypes = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];
  
  // User Roles
  static const String roleDonor = 'donor';
  static const String roleHospital = 'hospital';
  static const String roleAdmin = 'admin';
  
  // Hardcoded credentials for demo
  static const Map<String, Map<String, String>> demoCredentials = {
    'donor1': {'password': 'pass123', 'role': 'donor'},
    'hospital1': {'password': 'pass456', 'role': 'hospital'},
    'admin1': {'password': 'adminpass', 'role': 'admin'},
  };
}
