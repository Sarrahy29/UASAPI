import 'package:flutter/foundation.dart';
import '../models/reading_history.dart';

class NewsAppState extends ChangeNotifier {
  List<Article> _favorites = [];
  List<Article> _readingHistory = [];
  
  List<Article> get favorites => _favorites;
  List<Article> get readingHistory => _readingHistory;
  
  void initFavorites(List<Article> favorites) {
    _favorites = favorites;
    notifyListeners();
  }
  
  void addToFavorites(Article article) {
    if (!_favorites.any((a) => a.url == article.url)) {
      _favorites.add(article);
      notifyListeners();
    }
  }
  
  void removeFromFavorites(String url) {
    _favorites.removeWhere((a) => a.url == url);
    notifyListeners();
  }
  
  bool isFavorite(String url) {
    return _favorites.any((a) => a.url == url);
  }
  
  void toggleFavorite(Article article) {
    final index = _favorites.indexWhere((a) => a.url == article.url);
    if (index != -1) {
      _favorites.removeAt(index);
    } else {
      _favorites.add(article);
    }
    notifyListeners();
  }
  
  Future<void> loadReadingHistory() async {
    _readingHistory = await ReadingHistory.getHistory();
    notifyListeners();
  }
  
  Future<void> removeFromReadingHistory(String url) async {
    await ReadingHistory.removeFromHistory(url);
    await loadReadingHistory(); // Refresh the history
  }
  
  Future<void> clearReadingHistory() async {
    await ReadingHistory.clearHistory();
    await loadReadingHistory(); // Refresh the history
  }
}