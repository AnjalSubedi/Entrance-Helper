import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = "Entrance Nepal";
  static const String tagline = "Your Gateway to Engineering Excellence";

  // Branding Colors
  static const Color primaryColor = Color(0xFFC0392B); // Deep Red
  static const Color navyColor = Color(0xFF1A1A2E);    // Dark Navy
  static const Color whiteColor = Colors.white;

  // Exam Configurations
  static const List<String> examTypes = ['IOE', 'KU'];
  static const int testDurationMinutes = 120;
  static const double ioeNegativeMarking = -0.25;
  static const double kuNegativeMarking = 0.0;
  static const int singleTestPrice = 49; // NPR

  // Keys
  static const String secureAccessTokenKey = 'access_token';
  static const String secureRefreshTokenKey = 'refresh_token';
  static const String userSessionBox = 'user_session';
}
