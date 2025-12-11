## Panduan Konfigurasi API Key

Proyek ini menggunakan NewsAPI untuk mengambil data berita. Untuk menjalankan aplikasi secara lokal, Anda bisa menggunakan API key bawaan atau menggantinya dengan milik Anda sendiri.

### Langkah-langkah:

1. (Opsional) Jika ingin menggunakan API key Anda sendiri:
   - Kunjungi [https://newsapi.org/](https://newsapi.org/) dan daftar akun gratis
   - Dapatkan API key dari dashboard Anda
   - Buat file baru di `lib/config/local_config.dart` (file ini akan diabaikan oleh Git untuk keamanan)
   - Salin konten dari `lib/config/local_config.example.dart` ke file baru Anda
   - Ganti API key dengan milik Anda sendiri

2. Untuk menjalankan aplikasi dengan API key Anda sendiri:
   - Jalankan aplikasi dengan perintah berikut:
   ```bash
   flutter run --dart-define=NEWS_API_KEY=your_actual_api_key_here
   ```

### Catatan:
- Aplikasi saat ini menggunakan API key yang Anda tetapkan sebagai nilai default
- Jika Anda menjalankan aplikasi tanpa menentukan API key, maka nilai default akan digunakan

### Contoh file `lib/config/local_config.dart` (opsional):
```dart
class LocalConfig {
  static const String newsApiKey = 'YOUR_ACTUAL_API_KEY_HERE';
}
```

### Catatan Keamanan:
- API key saat ini muncul sebagai nilai default di kode sumber
- File `local_config.dart` akan diabaikan oleh Git berdasarkan konfigurasi di `.gitignore`
- Untuk deploy produksi, gunakan environment variables