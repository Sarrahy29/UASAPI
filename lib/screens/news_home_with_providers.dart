import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/reading_history.dart';
import '../widgets/category_selector.dart';
import '../providers/news_app_state.dart';
import '../utils/image_cache.dart' as image_cache_util;

class NewsWeHomeWithProviders extends StatefulWidget {
  const NewsWeHomeWithProviders({Key? key}) : super(key: key);

  @override
  State<NewsWeHomeWithProviders> createState() => _NewsWeHomeWithProvidersState();
}

import '../../config/api_config.dart';

class _NewsWeHomeWithProvidersState extends State<NewsWeHomeWithProviders> {

  List<Article> topNews = [];
  List<Article> allNews = [];
  List<Article> readingHistory = [];

  final TextEditingController searchController = TextEditingController();
  // No tabs needed since we're using category selector instead
  bool isLoading = true;
  int currentPage = 1;
  bool hasMore = true;
  String currentCategory = 'general'; // Add current category for horizontal scrolling
  String currentSearchQuery = ''; // Track current search query separately

  @override
  void initState() {
    super.initState();
    loadReadingHistory();
    fetchTopHeadlines();
    fetchAllNews();
  }

  Future<void> loadReadingHistory() async {
    final history = await ReadingHistory.getHistory();
    setState(() {
      readingHistory = history;
    });
  }

  // Multiple news categories untuk mendapatkan berita yang lebih beragam
  final List<String> categories = [
    'general',
    'business',
    'technology',
    'entertainment',
    'sports',
    'science',
    'health'
  ];

  Future<void> fetchTopHeadlines() async {
    try {
      // Mengambil dari multiple categories
      List<Article> allTopNews = [];

      for (String category in categories.take(3)) { // Ambil 3 kategori pertama
        final response = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/top-headlines?country=us&category=$category&pageSize=10&apiKey=${ApiConfig.newsApiKey}'),
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final articles = (data['articles'] as List)
              .map((article) => Article.fromJson(article))
              .where((article) =>
          article.urlToImage.isNotEmpty &&
              article.title != '[Removed]' &&
              article.description != null &&
              article.description!.isNotEmpty)
              .toList();

          // Validasi URL gambar dengan pendekatan paralel
          final validArticles = await image_cache_util.ImageCache.validateImagesInParallel(articles, (article) => article.urlToImage);
          allTopNews.addAll(validArticles);
        }
        await Future.delayed(const Duration(milliseconds: 100)); // Delay untuk avoid rate limit
      }

      // Remove duplicates berdasarkan URL
      allTopNews = allTopNews.fold([], (List<Article> unique, Article article) {
        if (!unique.any((a) => a.url == article.url)) {
          unique.add(article);
        }
        return unique;
      });

      // Shuffle untuk variasi
      allTopNews.shuffle();

      setState(() {
        topNews = allTopNews.take(15).toList(); // Ambil 15 artikel teratas
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching top headlines: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchAllNews({bool loadMore = false}) async {
    // Only fetch all news if there's no active search
    if (currentSearchQuery.isNotEmpty) {
      // If there's an active search, don't override it
      return;
    }

    if (!loadMore) {
      currentPage = 1;
      hasMore = true;
    }

    if (!hasMore && loadMore) return;

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/everything?q=news&language=en&page=$currentPage&pageSize=20&sortBy=publishedAt&apiKey=${ApiConfig.newsApiKey}'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final articles = (data['articles'] as List)
            .map((article) => Article.fromJson(article))
            .where((article) =>
        article.urlToImage.isNotEmpty &&
            article.title != '[Removed]' &&
            article.description != null &&
            article.description!.isNotEmpty)
            .toList();

        // Validasi URL gambar dengan pendekatan paralel
        final validArticles = await image_cache_util.ImageCache.validateImagesInParallel(articles, (article) => article.urlToImage);

        setState(() {
          if (loadMore) {
            allNews.addAll(validArticles);
          } else {
            allNews = validArticles;
          }

          // Check jika masih ada data yang bisa di-load
          if (validArticles.length < 20) {
            hasMore = false;
          } else {
            currentPage++;
          }
        });
      }
    } catch (e) {
      print('Error fetching all news: $e');
    }
  }

  Future<void> fetchNewsByCategory(String category) async {
    setState(() {
      currentCategory = category; // Update the current category
      isLoading = true;
      allNews = []; // Clear current news
    });

    try {
      // If there's an active search query, perform search within the category
      if (currentSearchQuery.isNotEmpty) {
        String apiUrl = '${ApiConfig.baseUrl}/everything?q=$currentSearchQuery&language=en&pageSize=30&apiKey=${ApiConfig.newsApiKey}&category=$category';
        final response = await http.get(Uri.parse(apiUrl));

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final articles = (data['articles'] as List)
              .map((article) => Article.fromJson(article))
              .where((article) =>
          article.urlToImage.isNotEmpty &&
              article.title != '[Removed]' &&
              article.description != null &&
              article.description!.isNotEmpty)
              .toList();

          // Validasi URL gambar dengan pendekatan paralel
          final validArticles = await image_cache_util.ImageCache.validateImagesInParallel(articles, (article) => article.urlToImage);

          setState(() {
            allNews = validArticles;
            isLoading = false;
          });
        }
      } else {
        // If no search query, fetch news by category as before
        final response = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/top-headlines?category=$category&pageSize=30&apiKey=${ApiConfig.newsApiKey}'),
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final articles = (data['articles'] as List)
              .map((article) => Article.fromJson(article))
              .where((article) =>
          article.urlToImage.isNotEmpty &&
              article.title != '[Removed]' &&
              article.description != null &&
              article.description!.isNotEmpty)
              .toList();

          // Validasi URL gambar dengan pendekatan paralel
          final validArticles = await image_cache_util.ImageCache.validateImagesInParallel(articles, (article) => article.urlToImage);

          setState(() {
            allNews = validArticles;
            isLoading = false;
          });
        }
      }
    } catch (e) {
      print('Error fetching news by category: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> searchNews(String query) async {
    if (query.trim().isEmpty) {
      // If search query is empty, return to category-based news
      currentSearchQuery = '';
      fetchNewsByCategory(currentCategory);
      return;
    }

    setState(() {
      isLoading = true;
      currentSearchQuery = query; // Store the current search query
    });

    try {
      String apiUrl;
      if (currentCategory == 'general') {
        // If general category is selected, search all news
        apiUrl = '${ApiConfig.baseUrl}/everything?q=$query&language=en&pageSize=30&apiKey=${ApiConfig.newsApiKey}';
      } else {
        // If specific category is selected, search within that category
        apiUrl = '${ApiConfig.baseUrl}/everything?q=$query&language=en&pageSize=30&apiKey=${ApiConfig.newsApiKey}&category=$currentCategory';
      }

      final response = await http.get(Uri.parse(apiUrl));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final articles = (data['articles'] as List)
            .map((article) => Article.fromJson(article))
            .where((article) =>
        article.urlToImage.isNotEmpty &&
            article.title != '[Removed]' &&
            article.description != null &&
            article.description!.isNotEmpty)
            .toList();

        // Validasi URL gambar dengan pendekatan paralel
        final validArticles = await image_cache_util.ImageCache.validateImagesInParallel(articles, (article) => article.urlToImage);

        setState(() {
          allNews = validArticles;
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error searching news: $e');
      setState(() => isLoading = false);
    }
  }

  // Fungsi untuk validasi URL gambar dengan caching
  Future<bool> isImageValid(String url) async {
    return await image_cache_util.ImageCache.isImageValid(url);
  }

  Future<void> addToReadingHistory(Article article) async {
    await ReadingHistory.addToHistory(article);
    loadReadingHistory(); // Refresh the history
  }

  String formatDate(String dateString) {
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
  }

  void _loadMoreNews() {
    if (!isLoading && hasMore) {
      fetchAllNews(loadMore: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final newsAppState = Provider.of<NewsAppState>(context);
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: const Color(0xFFDC2626),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'NewsWe',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.refresh,
                          color: Colors.white,
                          size: 28,
                        ),
                        onPressed: () {
                          setState(() => isLoading = true);
                          fetchTopHeadlines();
                          // Refresh based on current state (search or category)
                          if (currentSearchQuery.isNotEmpty) {
                            searchNews(currentSearchQuery);
                          } else {
                            fetchNewsByCategory(currentCategory);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Category Selector
                  CategorySelector(
                    currentCategory: currentCategory,
                    onCategoryChanged: (category) {
                      // Fetch news for the selected category
                      fetchNewsByCategory(category);
                    },
                    categories: categories,
                  ),
                  const SizedBox(height: 12),
                  // Search Bar
                  TextField(
                    controller: searchController,
                    onSubmitted: searchNews,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      hintText: 'Search news...',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      suffixIcon: searchController.text.isNotEmpty
                          ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: () {
                          searchController.clear();
                          // Clear search query and return to category-based news
                          setState(() {
                            currentSearchQuery = '';
                          });
                          fetchNewsByCategory(currentCategory);
                        },
                      )
                          : null,
                    ),
                    onChanged: (value) {
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),


            // Content
            Expanded(
              child: isLoading && !hasMore
                  ? const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFFDC2626),
                ),
              )
                  : NotificationListener<ScrollNotification>(
                onNotification: (ScrollNotification scrollInfo) {
                  if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent &&
                      hasMore) {
                    _loadMoreNews();
                  }
                  return false;
                },
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Horizontal Scroll - Top Stories
                      if (topNews.isNotEmpty)
                        Container(
                          color: Theme.of(context).cardColor,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Top Stories',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 200,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: topNews.length,
                                  itemBuilder: (context, index) {
                                    final article = topNews[index];
                                    return GestureDetector(
                                      onTap: () {
                                        // Add to reading history
                                        addToReadingHistory(article);
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                ArticleDetailScreen(
                                                  article: article,
                                                  isFavorite: newsAppState.isFavorite(article.url),
                                                  onToggleFavorite: () =>
                                                      newsAppState.toggleFavorite(article),
                                                  formatDate: formatDate,
                                                ),
                                          ),
                                        );
                                      },
                                      child: Container(
                                        width: 288,
                                        margin: const EdgeInsets.only(
                                            right: 16),
                                        child: Stack(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                              BorderRadius.circular(8),
                                              child: Image.network(
                                                article.urlToImage,
                                                width: double.infinity,
                                                height: double.infinity,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error, stackTrace) {
                                                  return Container(
                                                    color: Colors.grey[300],
                                                    child: const Center(
                                                      child: Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                            Positioned(
                                              bottom: 0,
                                              left: 0,
                                              right: 0,
                                              child: Container(
                                                padding:
                                                const EdgeInsets.all(16),
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin:
                                                    Alignment.topCenter,
                                                    end: Alignment
                                                        .bottomCenter,
                                                    colors: [
                                                      Colors.transparent,
                                                      Colors.black
                                                          .withOpacity(0.8),
                                                    ],
                                                  ),
                                                ),
                                                child: Text(
                                                  article.title,
                                                  maxLines: 2,
                                                  overflow:
                                                  TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight:
                                                    FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              top: 8,
                                              right: 8,
                                              child: GestureDetector(
                                                onTap: () =>
                                                    newsAppState.toggleFavorite(article),
                                                child: Container(
                                                  padding:
                                                  const EdgeInsets.all(
                                                      8),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    shape: BoxShape.circle,
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black
                                                            .withOpacity(0.3),
                                                        blurRadius: 4,
                                                        offset: const Offset(
                                                            0, 2),
                                                      ),
                                                    ],
                                                  ),
                                                  child: Icon(
                                                    newsAppState.isFavorite(article.url)
                                                        ? Icons.favorite
                                                        : Icons
                                                        .favorite_border,
                                                    color: newsAppState.isFavorite(
                                                        article.url)
                                                        ? const Color(
                                                        0xFFDC2626)
                                                        : Colors.grey[600],
                                                    size: 18,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Vertical List
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            ListView.builder(
                              shrinkWrap: true,
                              physics:
                              const NeverScrollableScrollPhysics(),
                              itemCount: allNews.length,
                              itemBuilder: (context, index) {
                                final article = allNews[index];
                                return GestureDetector(
                                  onTap: () {
                                    // Add to reading history
                                    addToReadingHistory(article);
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            ArticleDetailScreen(
                                              article: article,
                                              isFavorite: newsAppState.isFavorite(article.url),
                                              onToggleFavorite: () =>
                                                  newsAppState.toggleFavorite(article),
                                              formatDate: formatDate,
                                            ),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    margin:
                                    const EdgeInsets.only(bottom: 16),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).cardColor,
                                      borderRadius:
                                      BorderRadius.circular(8),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withOpacity(0.05),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                          const BorderRadius.only(
                                            topLeft: Radius.circular(8),
                                            bottomLeft:
                                            Radius.circular(8),
                                          ),
                                          child: Image.network(
                                            article.urlToImage,
                                            width: 128,
                                            height: 128,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return Container(
                                                width: 128,
                                                height: 128,
                                                color: Colors.grey[300],
                                                child: const Icon(Icons.image_not_supported, color: Colors.grey),
                                              );
                                            },
                                          ),
                                        ),
                                        Expanded(
                                          child: Padding(
                                            padding:
                                            const EdgeInsets.all(12),
                                            child: Column(
                                              crossAxisAlignment:
                                              CrossAxisAlignment
                                                  .start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Text(
                                                      article.sourceName,
                                                      style:
                                                      const TextStyle(
                                                        color: Color(
                                                            0xFFDC2626),
                                                        fontSize: 12,
                                                        fontWeight:
                                                        FontWeight
                                                            .w600,
                                                      ),
                                                    ),
                                                    const SizedBox(
                                                        width: 8),
                                                    Row(
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .access_time,
                                                          size: 12,
                                                          color: Colors
                                                              .grey[400],
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Text(
                                                          formatDate(article
                                                              .publishedAt),
                                                          style:
                                                          TextStyle(
                                                            color: Colors
                                                                .grey[
                                                            400],
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  article.title,
                                                  maxLines: 2,
                                                  overflow: TextOverflow
                                                      .ellipsis,
                                                  style: TextStyle(
                                                    fontWeight:
                                                    FontWeight.bold,
                                                    color: Theme.of(context).textTheme.bodyMedium?.color,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  article.description,
                                                  maxLines: 2,
                                                  overflow: TextOverflow
                                                      .ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    color:
                                                    Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () =>
                                              newsAppState.toggleFavorite(article),
                                          child: Padding(
                                            padding:
                                            const EdgeInsets.all(16),
                                            child: Icon(
                                              newsAppState.isFavorite(article.url)
                                                  ? Icons.favorite
                                                  : Icons.favorite_border,
                                              color: newsAppState.isFavorite(article.url)
                                                  ? const Color(0xFFDC2626)
                                                  : Colors.grey[600],
                                              size: 20,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (hasMore)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Center(
                                  child: isLoading
                                      ? const CircularProgressIndicator(color: Color(0xFFDC2626))
                                      : ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFDC2626),
                                    ),
                                    onPressed: _loadMoreNews,
                                    child: const Text('Load More News', style: TextStyle(color: Colors.white)),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

// Article Detail Screen (updated to use providers)
class ArticleDetailScreen extends StatelessWidget {
  final Article article;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final String Function(String) formatDate;

  const ArticleDetailScreen({
    Key? key,
    required this.article,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.formatDate,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: const Color(0xFFDC2626),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    'Back',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                child: Container(
                  color: Theme.of(context).cardColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Article Image
                      Image.network(
                        article.urlToImage,
                        width: double.infinity,
                        height: 300,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: double.infinity,
                            height: 300,
                            color: Colors.grey[300],
                            child: const Center(
                              child: Icon(Icons.image_not_supported, size: 80, color: Colors.grey),
                            ),
                          );
                        },
                      ),

                      // Article Content
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  article.sourceName,
                                  style: const TextStyle(
                                    color: Color(0xFFDC2626),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.access_time,
                                      size: 14,
                                      color: Colors.grey[500],
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      formatDate(article.publishedAt),
                                      style: TextStyle(
                                        color: Colors.grey[500],
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: Icon(
                                    isFavorite
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: isFavorite
                                        ? const Color(0xFFDC2626)
                                        : Colors.grey[600],
                                  ),
                                  onPressed: onToggleFavorite,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (article.author != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Text(
                                  'By ${article.author}',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),
                            Text(
                              article.title,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).textTheme.titleLarge?.color,
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (article.content != null)
                              Text(
                                article.content!
                                    .replaceAll(RegExp(r'\[\+\d+ chars\]'), ''),
                                style: TextStyle(
                                  fontSize: 18,
                                  height: 1.6,
                                  color: Theme.of(context).textTheme.bodyMedium?.color,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}