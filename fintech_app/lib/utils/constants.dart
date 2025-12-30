import 'package:flutter/material.dart';

class Constants {
  static const Color kPrimaryAccent = Color.fromARGB(255, 103, 45, 175);
  static const Color kPrimaryColor = Color(0xFF4A148C);
  static const Color kPrimaryDark = Color.fromARGB(255, 175, 24, 100);
  static const Color kIconBgDark = Color.fromARGB(255, 174, 120, 241);
  static Color kIconBgLight = Color(0xFF4A148C).withAlpha(10);
  static const Color kPrimaryGray = Colors.blueGrey;
  static const Color kSecondaryColor = Color.fromARGB(255, 57, 57, 57);
  static const Color kWhiteColor = Colors.white;
  static const Color kDangerColor = Colors.red;
  static const String kAppName = 'Transakt';

  const Constants._();
}

class SupabaseConfig {
  static const String url = 'https://tcqeiepxmiiarhxoueaz.supabase.co';
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InRjcWVpZXB4bWlpYXJoeG91ZWF6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDA0Njg5NjIsImV4cCI6MjA1NjA0NDk2Mn0.PSt3hVnSlSAt3XkirKYo3HwwOa3LBQ3ygiUC7hzJtVo';
}
