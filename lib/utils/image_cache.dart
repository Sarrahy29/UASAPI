import 'package:http/http.dart' as http;
import 'dart:async';

class ImageCache {
  // Cache untuk menyimpan status validasi gambar
  static final Map<String, bool> _imageValidationCache = {};
  
  // Cache untuk menyimpan gambar yang sudah diunduh
  static final Map<String, String> _downloadedImageCache = {};
  
  // Timer untuk membersihkan cache secara berkala (opsional)
  static Timer? _cacheCleanupTimer;
  
  static Future<bool> isImageValid(String url) async {
    if (url.isEmpty) return false;
    
    // Cek apakah URL sudah pernah divalidasi sebelumnya
    if (_imageValidationCache.containsKey(url)) {
      return _imageValidationCache[url]!;
    }
    
    try {
      // Gunakan HEAD request untuk validasi tanpa mengunduh seluruh gambar
      final response = await http.head(Uri.parse(url)).timeout(
        const Duration(seconds: 5), // Timeout lebih pendek
      );
      
      bool isValid = response.statusCode == 200;
      
      // Simpan hasil validasi ke cache
      _imageValidationCache[url] = isValid;
      
      return isValid;
    } catch (e) {
      // Jika validasi gagal, anggap gambar tidak valid dan simpan ke cache
      _imageValidationCache[url] = false;
      return false;
    }
  }
  
  // Membersihkan cache (bisa dipanggil saat diperlukan)
  static void clearCache() {
    _imageValidationCache.clear();
    _downloadedImageCache.clear();
  }
  
  // Menghapus entry cache yang lama (opsional)
  static void startCacheCleanup() {
    _cacheCleanupTimer = Timer.periodic(const Duration(hours: 1), (timer) {
      // Hapus cache yang lebih dari 1 jam
      _imageValidationCache.clear();
    });
  }
  
  static void stopCacheCleanup() {
    _cacheCleanupTimer?.cancel();
  }
  
  // Fungsi untuk mendapatkan entry dari cache validasi
  static bool? getCachedValidation(String url) {
    return _imageValidationCache[url];
  }

  // Fungsi untuk validasi banyak gambar sekaligus dengan pendekatan paralel
  static Future<List<T>> validateImagesInParallel<T>(
    List<T> items,
    String Function(T item) getUrlFunction
  ) async {
    if (items.isEmpty) return [];

    // Gunakan Future.wait untuk validasi paralel
    final validationFutures = items.map((item) async {
      bool isValid = await isImageValid(getUrlFunction(item));
      return isValid ? item : null;
    }).toList();

    final results = await Future.wait(validationFutures);

    // Filter artikel yang valid
    return results.where((item) => item != null).cast<T>().toList();
  }
}