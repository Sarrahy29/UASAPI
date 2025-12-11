import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

class Article {
  final String title;
  final String description;
  final String url;
  final String urlToImage;
  final String publishedAt;
  final String sourceName;
  final String? author;
  final String? content;

  Article({
    required this.title,
    required this.description,
    required this.url,
    required this.urlToImage,
    required this.publishedAt,
    required this.sourceName,
    this.author,
    this.content,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'url': url,
      'urlToImage': urlToImage,
      'publishedAt': publishedAt,
      'sourceName': sourceName,
      'author': author,
      'content': content,
    };
  }

  factory Article.fromJson(Map<String, dynamic> json) {
    return Article(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      url: json['url'] ?? '',
      urlToImage: json['urlToImage'] ?? '',
      publishedAt: json['publishedAt'] ?? '',
      sourceName: json['sourceName'] ?? '',
      author: json['author'],
      content: json['content'],
    );
  }
}

class ReadingHistory {
  static const String _historyKey = 'reading_history';

  static Future<void> addToHistory(Article article) async {
    final prefs = await SharedPreferences.getInstance();
    final history = await getHistory();
    
    // Remove duplicate if exists
    history.removeWhere((item) => item.url == article.url);
    
    // Add to the beginning of the list
    history.insert(0, article);
    
    // Keep only the last 50 items
    if (history.length > 50) {
      history.removeRange(50, history.length);
    }
    
    await prefs.setString(_historyKey, jsonEncode(history.map((e) => e.toJson()).toList()));
  }

  static Future<List<Article>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_historyKey);
    
    if (jsonString == null) {
      return [];
    }
    
    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((json) => Article.fromJson(json)).toList();
    } catch (e) {
      print('Error parsing history: $e');
      return [];
    }
  }

  static Future<void> removeFromHistory(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final history = await getHistory();
    
    history.removeWhere((item) => item.url == url);
    
    await prefs.setString(_historyKey, jsonEncode(history.map((e) => e.toJson()).toList()));
  }

  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }
}