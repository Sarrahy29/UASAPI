import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/reading_history.dart';
import '../http_helper.dart';
import '../utils/image_cache.dart' as image_cache_util;

import '../config/api_config.dart';

class NewsQueryService {
  
  // Metode untuk mencari berita berdasarkan kata kunci
  Future<List<Article>> searchNews(String query) async {
    if (query.trim().isEmpty) {
      // Jika query kosong, kembalikan berita terbaru
      return await fetchLatestNews();
    }

    try {
      final url = '${ApiConfig.baseUrl}/everything?q=$query&language=en&pageSize=30&apiKey=${ApiConfig.newsApiKey}';
      final response = await HttpHelper.getJson(url);
      
      if (response != null && response['status'] == 'ok') {
        final articles = (response['articles'] as List)
            .map((article) => Article.fromJson(article))
            .where((article) =>
                article.urlToImage.isNotEmpty &&
                article.title != '[Removed]' &&
                article.description != null &&
                article.description!.isNotEmpty)
            .toList();
        
        // Validasi URL gambar
        final validArticles = <Article>[];
        for (var article in articles) {
          if (await _isImageValid(article.urlToImage)) {
            validArticles.add(article);
          }
        }
        
        return validArticles;
      } else {
        print('Error searching news: ${response?['message']}');
        return [];
      }
    } catch (e) {
      print('Exception in searchNews: $e');
      return [];
    }
  }
  
  // Metode untuk mendapatkan berita berdasarkan kategori
  Future<List<Article>> getNewsByCategory(String category) async {
    try {
      final url = '${ApiConfig.baseUrl}/top-headlines?category=$category&pageSize=30&apiKey=${ApiConfig.newsApiKey}';
      print('Fetching news from URL: $url');
      final response = await HttpHelper.getJson(url);

      if (response != null && response['status'] == 'ok') {
        print('API response status: ${response['status']}');
        print('Number of articles from API: ${response['articles']?.length ?? 0}');

        final articles = (response['articles'] as List?)
            ?.map((article) => Article.fromJson(article))
            .where((article) =>
                article.urlToImage.isNotEmpty &&
                article.title != '[Removed]' &&
                article.description != null &&
                article.description!.isNotEmpty)
            .toList() ?? [];

        print('After initial filtering in getNewsByCategory: ${articles.length} articles');

        // Validasi URL gambar dengan pendekatan paralel
        final validArticles = await _validateImagesInParallel(articles);
        print('After validation in getNewsByCategory: ${validArticles.length} articles');

        // Jika tidak ada artikel valid, coba dengan kriteria yang lebih longgar
        if (validArticles.isEmpty) {
          print('No valid articles found with strict filtering, trying with basic articles');

          final basicArticles = (response['articles'] as List?)
              ?.map((article) => Article.fromJson(article))
              .toList() ?? [];

          print('Basic articles count: ${basicArticles.length}');

          // Ambil sebagian artikel sebagai fallback, tanpa validasi gambar ketat
          return basicArticles.take(10).toList(); // Ambil maksimal 10 artikel sebagai fallback
        }

        return validArticles;
      } else {
        print('Error fetching news by category: ${response?['message']}');
        return [];
      }
    } catch (e) {
      print('Exception in getNewsByCategory: $e');
      // Fallback: kembalikan beberapa dummy data jika API benar-benar gagal
      return [
        Article(
          title: "Connection Error",
          description: "Failed to load news. Please check your internet connection and API key.",
          url: "",
          urlToImage: "",
          publishedAt: DateTime.now().toIso8601String(),
          sourceName: "NewsWe App",
        )
      ];
    }
  }
  
  // Metode untuk mendapatkan berita terbaru (tanpa filter)
  Future<List<Article>> fetchLatestNews() async {
    try {
      final url = '${ApiConfig.baseUrl}/everything?q=news&language=en&pageSize=30&sortBy=publishedAt&apiKey=${ApiConfig.newsApiKey}';
      final response = await HttpHelper.getJson(url);
      
      if (response != null && response['status'] == 'ok') {
        final articles = (response['articles'] as List)
            .map((article) => Article.fromJson(article))
            .where((article) =>
                article.urlToImage.isNotEmpty &&
                article.title != '[Removed]' &&
                article.description != null &&
                article.description!.isNotEmpty)
            .toList();

        // Validasi URL gambar dengan pendekatan paralel
        final validArticles = await _validateImagesInParallel(articles);

        return validArticles;
      } else {
        print('Error fetching latest news: ${response?['message']}');
        return [];
      }
    } catch (e) {
      print('Exception in fetchLatestNews: $e');
      return [];
    }
  }
  
  // Metode untuk mendapatkan berita teratas
  Future<List<Article>> fetchTopHeadlines() async {
    try {
      final List<String> categories = [
        'general', 'business', 'technology', 
        'entertainment', 'sports', 'science', 'health'
      ];
      
      final allTopNews = <Article>[];
      
      for (String category in categories.take(3)) {
        final url = '${ApiConfig.baseUrl}/top-headlines?country=us&category=$category&pageSize=10&apiKey=${ApiConfig.newsApiKey}';
        final response = await HttpHelper.getJson(url);
        
        if (response != null && response['status'] == 'ok') {
          final articles = (response['articles'] as List)
              .map((article) => Article.fromJson(article))
              .where((article) =>
                  article.urlToImage.isNotEmpty &&
                  article.title != '[Removed]' &&
                  article.description != null &&
                  article.description!.isNotEmpty)
              .toList();

          // Validasi URL gambar dengan pendekatan paralel
          final validArticles = await _validateImagesInParallel(articles);
          allTopNews.addAll(validArticles);
        }
        await Future.delayed(const Duration(milliseconds: 100)); // Delay untuk avoid rate limit
      }
      
      // Remove duplicates berdasarkan URL
      final uniqueArticles = <Article>[];
      for (var article in allTopNews) {
        if (!uniqueArticles.any((a) => a.url == article.url)) {
          uniqueArticles.add(article);
        }
      }
      
      // Shuffle untuk variasi
      uniqueArticles.shuffle();
      
      return uniqueArticles.take(15).toList();
    } catch (e) {
      print('Exception in fetchTopHeadlines: $e');
      return [];
    }
  }
  
  // Metode untuk kombinasi pencarian dan filter kategori
  Future<List<Article>> searchNewsByCategory(String query, String category) async {
    if (query.trim().isEmpty) {
      return await getNewsByCategory(category);
    }

    try {
      // Kita harus menggunakan everything endpoint karena top-headlines tidak mendukung pencarian teks
      final url = '${ApiConfig.baseUrl}/everything?q=$query+category:$category&language=en&pageSize=30&apiKey=${ApiConfig.newsApiKey}';
      final response = await HttpHelper.getJson(url);

      if (response != null && response['status'] == 'ok') {
        final articles = (response['articles'] as List)
            .map((article) => Article.fromJson(article))
            .where((article) =>
                article.urlToImage.isNotEmpty &&
                article.title != '[Removed]' &&
                article.description != null &&
                article.description!.isNotEmpty)
            .toList();

        // Validasi URL gambar dengan pendekatan paralel
        final validArticles = await _validateImagesInParallel(articles);

        return validArticles;
      } else {
        print('Error searching news by category: ${response?['message']}');
        return [];
      }
    } catch (e) {
      print('Exception in searchNewsByCategory: $e');
      return [];
    }
  }

  // Metode untuk mencari berita yang bisa digunakan untuk Top Stories
  Future<List<Article>> searchTopStories(String query) async {
    if (query.trim().isEmpty) {
      return await fetchTopHeadlines();
    }

    try {
      final url = '${ApiConfig.baseUrl}/everything?q=$query&language=en&pageSize=15&sortBy=popularity&apiKey=${ApiConfig.newsApiKey}';
      final response = await HttpHelper.getJson(url);

      if (response != null && response['status'] == 'ok') {
        final articles = (response['articles'] as List)
            .map((article) => Article.fromJson(article))
            .where((article) =>
                article.urlToImage.isNotEmpty &&
                article.title != '[Removed]' &&
                article.description != null &&
                article.description!.isNotEmpty)
            .toList();

        // Validasi URL gambar
        final validArticles = <Article>[];
        for (var article in articles) {
          if (await _isImageValid(article.urlToImage)) {
            validArticles.add(article);
          }
        }

        // Acak hasil untuk variasi
        validArticles.shuffle();
        return validArticles.take(15).toList();
      } else {
        print('Error searching top stories: ${response?['message']}');
        return [];
      }
    } catch (e) {
      print('Exception in searchTopStories: $e');
      return [];
    }
  }
  
  // Fungsi untuk validasi URL gambar dengan caching
  Future<bool> _isImageValid(String url) async {
    return await image_cache_util.ImageCache.isImageValid(url);
  }

  // Fungsi untuk mendapatkan top headlines berdasarkan kategori tertentu
  Future<List<Article>> getTopHeadlinesByCategory(String category) async {
    try {
      final url = '${ApiConfig.baseUrl}/top-headlines?category=$category&pageSize=15&apiKey=${ApiConfig.newsApiKey}';
      print('Fetching top headlines from URL: $url');
      final response = await HttpHelper.getJson(url);

      if (response != null && response['status'] == 'ok') {
        print('Top headlines API response status: ${response['status']}');
        print('Number of top headlines from API: ${response['articles']?.length ?? 0}');

        final articles = (response['articles'] as List?)
            ?.map((article) => Article.fromJson(article))
            .where((article) =>
                article.urlToImage.isNotEmpty &&
                article.title != '[Removed]' &&
                article.description != null &&
                article.description!.isNotEmpty)
            .toList() ?? [];

        print('After initial filtering in getTopHeadlinesByCategory: ${articles.length} articles');

        // Validasi URL gambar dengan pendekatan paralel
        final validArticles = await _validateImagesInParallel(articles);
        print('After validation in getTopHeadlinesByCategory: ${validArticles.length} articles');

        // Jika tidak ada artikel valid, coba dengan kriteria yang lebih longgar
        if (validArticles.isEmpty) {
          print('No valid top headlines found with strict filtering, trying with basic articles');

          final basicArticles = (response['articles'] as List?)
              ?.map((article) => Article.fromJson(article))
              .toList() ?? [];

          print('Basic top headlines count: ${basicArticles.length}');

          // Ambil sebagian artikel sebagai fallback, tanpa validasi gambar ketat
          return basicArticles.take(5).toList(); // Ambil maksimal 5 artikel sebagai fallback
        }

        return validArticles;
      } else {
        print('Error fetching top headlines by category: ${response?['message']}');
        return [];
      }
    } catch (e) {
      print('Exception in getTopHeadlinesByCategory: $e');
      // Fallback: kembalikan beberapa dummy data jika API benar-benar gagal
      return [
        Article(
          title: "Connection Error - Top Stories",
          description: "Failed to load top stories. Please check your internet connection and API key.",
          url: "",
          urlToImage: "",
          publishedAt: DateTime.now().toIso8601String(),
          sourceName: "NewsWe App",
        )
      ];
    }
  }

  // Fungsi untuk validasi banyak gambar sekaligus dengan pendekatan paralel
  Future<List<Article>> _validateImagesInParallel(List<Article> articles) async {
    if (articles.isEmpty) return [];

    // Gunakan Future.wait untuk validasi paralel
    final validationFutures = articles.map((article) async {
      bool isValid = await _isImageValid(article.urlToImage);
      return isValid ? article : null;
    }).toList();

    final results = await Future.wait(validationFutures);

    // Filter artikel yang valid
    return results.where((article) => article != null).cast<Article>().toList();
  }
}