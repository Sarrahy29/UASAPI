import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'models/reading_history.dart';
import 'widgets/category_selector.dart';
import 'providers/theme_provider.dart';
import 'providers/news_app_state.dart';
import 'screens/home_with_navigation.dart';
import 'services/news_query_service.dart';
import 'utils/image_cache.dart' as image_cache_util;

void main() {
  runApp(const NewsWeApp());
}

class NewsWeApp extends StatelessWidget {
  const NewsWeApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => NewsAppState()),
        ChangeNotifierProvider(create: (_) => UserProvider()), // Added database provider
      ],
      child: Consumer3<ThemeProvider, NewsAppState, UserProvider>(
        builder: (context, themeProvider, newsAppState, userProvider, child) {
          // Initialize the database when app starts
          userProvider.initializeDatabase();
          return MaterialApp(
            title: 'NewsWe',
            theme: themeProvider.themeData,
            home: NewsWeHomeWithNavigation(),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}


class NewsWeHome extends StatefulWidget {
  const NewsWeHome({Key? key}) : super(key: key);

  @override
  State<NewsWeHome> createState() => _NewsWeHomeState();
}

class _NewsWeHomeState extends State<NewsWeHome> {
  final NewsQueryService _newsQueryService = NewsQueryService();

  List<Article> topNews = [];
  List<Article> originalTopNews = [];
  List<Article> allNews = [];
  List<Article> favorites = [];
  List<Article> readingHistory = [];

  final TextEditingController searchController = TextEditingController();
  int activeTab = 0; // 0: Trending, 1: Latest, 2: Favorites
  bool isLoading = true;
  int currentPage = 1;
  bool hasMore = true;
  String currentCategory = 'general'; // Add current category for horizontal scrolling

  @override
  void initState() {
    super.initState();
    loadReadingHistory();
    fetchNewsByCategory(currentCategory); // Gunakan kategori default saat inisialisasi
    fetchAllNews();
  }

  Future<void> loadReadingHistory() async {
    final history = await ReadingHistory.getHistory();
    setState(() {
      readingHistory = history;
    });
  }

  Future<void> addToReadingHistory(Article article) async {
    await ReadingHistory.addToHistory(article);
    loadReadingHistory(); // Refresh the history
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
      final articles = await _newsQueryService.fetchTopHeadlines();
      setState(() {
        topNews = articles;
        originalTopNews = List.from(articles); // Simpan salinan asli
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching top headlines: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchAllNews({bool loadMore = false}) async {
    if (!loadMore) {
      currentPage = 1;
      hasMore = true;
    }

    if (!hasMore && loadMore) return;

    try {
      final articles = await _newsQueryService.fetchLatestNews();
      print('Fetch latest news result: ${articles.length} articles');
      setState(() {
        allNews = articles;
        hasMore = false; // Untuk sementara, karena NewsQueryService tidak menyediakan load more
      });
    } catch (e) {
      print('Error fetching all news: $e');
    }
  }

  Future<void> fetchNewsByCategory(String category) async {
    setState(() {
      isLoading = true;
      hasMore = true; // Reset hasMore saat mengambil data baru
      allNews = []; // Clear current news
    });

    try {
      final articles = await _newsQueryService.getNewsByCategory(category);
      print('Fetched ${articles.length} articles for category $category');
      // Ambil top stories sesuai kategori
      final topStories = await _newsQueryService.getTopHeadlinesByCategory(category);
      print('Fetched ${topStories.length} top stories for category $category');

      if (articles.isEmpty) {
        print('Warning: No articles fetched for category $category');
      }

      setState(() {
        allNews = articles;
        topNews = topStories; // Update top stories sesuai kategori
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching news by category: $e');
      setState(() => isLoading = false);
    }
  }

  // Method untuk menggabungkan pencarian dan kategori (jika diperlukan)
  Future<void> searchNewsByCategory(String query, String category) async {
    if (query.trim().isEmpty) {
      fetchNewsByCategory(category);
      return;
    }

    setState(() {
      isLoading = true;
      hasMore = true; // Reset hasMore saat pencarian
    });

    try {
      final articles = await _newsQueryService.searchNewsByCategory(query, category);
      final topStories = await _newsQueryService.searchTopStories(query);

      setState(() {
        allNews = articles;
        topNews = topStories; // Tampilkan top stories hasil pencarian
        isLoading = false;
      });
    } catch (e) {
      print('Error searching news by category: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> searchNews(String query) async {
    if (query.trim().isEmpty) {
      fetchAllNews();
      setState(() {
        topNews = List.from(originalTopNews); // Kembali ke top headlines normal
      });
      return;
    }

    setState(() {
      isLoading = true;
      hasMore = true; // Reset hasMore saat pencarian
    });

    try {
      final articles = await _newsQueryService.searchNews(query);
      final topStories = await _newsQueryService.searchTopStories(query);

      print('Search result: ${articles.length} articles for query "$query"');
      print('Top stories result: ${topStories.length} for query "$query"');

      setState(() {
        allNews = articles;
        topNews = topStories; // Tampilkan top stories hasil pencarian
        isLoading = false;
      });
    } catch (e) {
      print('Error searching news: $e');
      setState(() => isLoading = false);
    }
  }


  void toggleFavorite(Article article) {
    setState(() {
      final index = favorites.indexWhere((a) => a.url == article.url);
      if (index != -1) {
        favorites.removeAt(index);
      } else {
        favorites.add(article);
      }
    });
  }

  bool isFavorite(Article article) {
    return favorites.any((a) => a.url == article.url);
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
    return Scaffold(
      backgroundColor: Colors.grey[50],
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
                          fetchNewsByCategory(currentCategory);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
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
                          setState(() => activeTab = 1);
                          fetchNewsByCategory(currentCategory); // Fetch kembali dengan kategori saat ini
                        },
                      )
                          : null,
                    ),
                    onChanged: (value) {
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 12),
                  // Category Selector
                  CategorySelector(
                    currentCategory: currentCategory,
                    onCategoryChanged: (category) {
                      setState(() {
                        currentCategory = category;
                        // Bersihkan search input saat pindah kategori
                        if (searchController.text.trim().isNotEmpty) {
                          searchController.clear();
                        }
                      });
                      // Fetch berita berdasarkan kategori yang dipilih
                      fetchNewsByCategory(category);
                    },
                    categories: categories,
                  ),
                ],
              ),
            ),

            // Tabs
            Container(
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => activeTab = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: activeTab == 0
                                  ? const Color(0xFFDC2626)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.trending_up,
                              size: 18,
                              color: activeTab == 0
                                  ? const Color(0xFFDC2626)
                                  : Colors.grey[600],
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Trending',
                              style: TextStyle(
                                color: activeTab == 0
                                    ? const Color(0xFFDC2626)
                                    : Colors.grey[600],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => activeTab = 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: activeTab == 1
                                  ? const Color(0xFFDC2626)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          'Latest',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: activeTab == 1
                                ? const Color(0xFFDC2626)
                                : Colors.grey[600],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => activeTab = 2),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: activeTab == 2
                                  ? const Color(0xFFDC2626)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.favorite,
                              size: 18,
                              color: activeTab == 2
                                  ? const Color(0xFFDC2626)
                                  : Colors.grey[600],
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Favorites',
                              style: TextStyle(
                                color: activeTab == 2
                                    ? const Color(0xFFDC2626)
                                    : Colors.grey[600],
                                fontWeight: FontWeight.w600,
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
                      activeTab == 1 &&
                      hasMore) {
                    _loadMoreNews();
                  }
                  return false;
                },
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Horizontal Scroll - Top Stories
                      if (activeTab == 0 && topNews.isNotEmpty)
                        Container(
                          color: Colors.white,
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
                                                  isFavorite:
                                                  isFavorite(article),
                                                  onToggleFavorite: () =>
                                                      toggleFavorite(article),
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
                                                    toggleFavorite(article),
                                                child: Container(
                                                  padding:
                                                  const EdgeInsets.all(
                                                      8),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    isFavorite(article)
                                                        ? Icons.favorite
                                                        : Icons
                                                        .favorite_border,
                                                    color: isFavorite(
                                                        article)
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
                        child: activeTab == 2 && favorites.isEmpty
                            ? Center(
                          child: Column(
                            children: [
                              const SizedBox(height: 48),
                              Icon(
                                Icons.favorite_border,
                                size: 48,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No favorites yet',
                                style: TextStyle(
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        )
                            : Column(
                          children: [
                            ListView.builder(
                              shrinkWrap: true,
                              physics:
                              const NeverScrollableScrollPhysics(),
                              itemCount: activeTab == 2
                                  ? favorites.length
                                  : allNews.length,
                              itemBuilder: (context, index) {
                                final article = activeTab == 2
                                    ? favorites[index]
                                    : allNews[index];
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
                                              isFavorite: isFavorite(article),
                                              onToggleFavorite: () =>
                                                  toggleFavorite(article),
                                              formatDate: formatDate,
                                            ),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    margin:
                                    const EdgeInsets.only(bottom: 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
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
                                                  style: const TextStyle(
                                                    fontWeight:
                                                    FontWeight.bold,
                                                    color: Colors.black87,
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
                                              toggleFavorite(article),
                                          child: Padding(
                                            padding:
                                            const EdgeInsets.all(16),
                                            child: Icon(
                                              isFavorite(article)
                                                  ? Icons.favorite
                                                  : Icons.favorite_border,
                                              color: isFavorite(article)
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
                            if (activeTab == 1 && hasMore)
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

// Article Detail Screen (tetap sama)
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
      backgroundColor: Colors.grey[50],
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
                  color: Colors.white,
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
                            Text(
                              article.title,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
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
                              article.description,
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.6,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (article.content != null)
                              Text(
                                article.content!
                                    .replaceAll(RegExp(r'\[\+\d+ chars\]'), ''),
                                style: const TextStyle(
                                  fontSize: 18,
                                  height: 1.6,
                                  color: Colors.black87,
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