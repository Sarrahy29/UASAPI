import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'dart:async';

class HttpHelper {
  // Fungsi untuk melakukan GET request dengan penanganan error yang lengkap
  static Future<Map<String, dynamic>?> getJson(String url) async {
    try {
      // Tambahkan timeout untuk mencegah permintaan terlalu lama
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'User-Agent': 'FlutterApp/1.0', // Beberapa server memerlukan user agent
        },
      ).timeout(Duration(seconds: 30)); // Timeout 30 detik

      // Cek status code
      if (response.statusCode == 200) {
        // Parsing JSON response
        return json.decode(response.body);
      } else {
        print('HTTP Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } on SocketException {
      // Error koneksi jaringan
      print('SocketException: Tidak dapat terhubung ke server. Cek koneksi internet Anda.');
      return null;
    } on http.ClientException {
      // Error dari klien HTTP
      print('ClientException: Terjadi kesalahan pada permintaan HTTP.');
      return null;
    } on FormatException {
      // Error parsing JSON
      print('FormatException: Format data yang diterima tidak valid.');
      return null;
    } on TimeoutException {
      // Timeout error
      print('TimeoutException: Permintaan terlalu lama. Coba lagi nanti.');
      return null;
    } catch (e) {
      // Error lainnya
      print('Error tidak terduga: $e');
      return null;
    }
  }

  // Fungsi untuk melakukan POST request
  static Future<Map<String, dynamic>?> postJson(String url, Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'User-Agent': 'FlutterApp/1.0',
        },
        body: json.encode(data),
      ).timeout(Duration(seconds: 30));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        print('HTTP POST Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } on SocketException {
      print('SocketException saat POST: Tidak dapat terhubung ke server.');
      return null;
    } on TimeoutException {
      print('TimeoutException saat POST: Permintaan terlalu lama.');
      return null;
    } catch (e) {
      print('Error POST tidak terduga: $e');
      return null;
    }
  }
}