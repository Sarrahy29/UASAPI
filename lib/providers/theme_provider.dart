import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  bool _isDarkTheme = false;

  bool get isDarkTheme => _isDarkTheme;

  ThemeProvider() {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkTheme = prefs.getBool('dark_mode') ?? false;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkTheme = !_isDarkTheme;
    notifyListeners();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', _isDarkTheme);
  }

  ThemeData get themeData {
    return _isDarkTheme 
        ? ThemeData(
            primaryColor: const Color(0xFFDC2626),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFDC2626),
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFF121212),
            cardColor: const Color(0xFF1E1E1E),
            textTheme: const TextTheme(
              bodyMedium: TextStyle(color: Colors.white),
              titleMedium: TextStyle(color: Colors.white),
            ),
          )
        : ThemeData(
            primaryColor: const Color(0xFFDC2626),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFDC2626),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          );
  }
}