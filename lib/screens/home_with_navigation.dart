import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'reading_history_screen.dart';
import 'favorites_screen.dart';
import 'settings_screen.dart';
import '../models/reading_history.dart';
import '../providers/theme_provider.dart';
import '../providers/news_app_state.dart';
import 'news_home_with_providers.dart';

class NewsWeHomeWithNavigation extends StatefulWidget {
  const NewsWeHomeWithNavigation({Key? key}) : super(key: key);

  @override
  State<NewsWeHomeWithNavigation> createState() => _NewsWeHomeWithNavigationState();
}

class _NewsWeHomeWithNavigationState extends State<NewsWeHomeWithNavigation> {
  int _currentIndex = 0;
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDarkMode = prefs.getBool('dark_mode') ?? false;
    if (mounted) {
      setState(() {
        _isDarkMode = isDarkMode;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final newsAppState = Provider.of<NewsAppState>(context);

    Widget currentScreen;
    switch (_currentIndex) {
      case 0:
        currentScreen = const NewsWeHomeWithProviders();
        break;
      case 1:
        currentScreen = const ReadingHistoryScreen();
        break;
      case 2:
        // Create the FavoritesScreen with the current favorites
        currentScreen = Consumer<NewsAppState>(
          builder: (context, newsState, child) {
            return FavoritesScreen(
              favorites: newsState.favorites,
              onToggleFavorite: (Article article) {
                newsState.toggleFavorite(article);
              },
              formatDate: (String dateString) {
                try {
                  final date = DateTime.parse(dateString);
                  final now = DateTime.now();
                  final difference = now.difference(date);

                  if (difference.inMinutes < 60) {
                    return '${difference.inMinutes}m ago';
                  } else if (difference.inHours < 24) {
                    return '${difference.inHours}h ago';
                  } else {
                    return '${difference.inDays}d ago';
                  }
                } catch (e) {
                  return 'Recently';
                }
              },
            );
          },
        );
        break;
      case 3:
        currentScreen = const SettingsScreen();
        break;
      default:
        currentScreen = const NewsWeHomeWithProviders();
    }

    return Scaffold(
      body: currentScreen,
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        selectedItemColor: const Color(0xFFDC2626),
        unselectedItemColor: Colors.grey[600],
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'Favorites',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}