// lib/features/scan/data/scan_repository.dart
// Repositori untuk API scan (analyze & save)
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../../core/network/api_client.dart';
import '../domain/scan_result.dart';
import '../../history/domain/scan_history.dart';

class ScanRepository {
  final Dio _dio = ApiClient.dio;

  /// Kirim foto ke backend untuk dianalisis (POST /scans/analyze).
  ///
  /// Menerima bytes (bukan `File`) agar kompatibel di Android maupun web.
  Future<ScanResult> analyze(
    Uint8List originalBytes, {
    String filename = 'upload.jpg',
  }) async {
    // Kompres gambar sebelum upload (sisi terpanjang maks 1280px).
    // Jika kompresi tidak tersedia di platform tertentu, pakai bytes asli.
    Uint8List bytes = originalBytes;
    try {
      final compressed = await FlutterImageCompress.compressWithList(
        originalBytes,
        minWidth: 1280,
        minHeight: 1280,
        quality: 85,
      );
      if (compressed.isNotEmpty) bytes = compressed;
    } catch (_) {
      bytes = originalBytes;
    }

    final formData = FormData.fromMap({
      'image': MultipartFile.fromBytes(
        bytes,
        filename: filename.isEmpty ? 'upload.jpg' : filename,
      ),
    });

    try {
      final response = await _dio.post('/api/v1/scans/analyze', data: formData);
      return ScanResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiClient.extractErrorMessage(e);
    }
  }

  /// Simpan hasil scan ke database (POST /scans).
  ///
  /// Seluruh nilai diambil langsung dari objek [result] yang sama dengan yang
  /// ditampilkan di layar hasil, tanpa menghitung ulang skor.
  Future<ScanHistoryItem> saveResult(
    ScanResult result, {
    Uint8List? imageBytes,
  }) async {
    try {
      String? imagePath;
      if (imageBytes != null && imageBytes.isNotEmpty) {
        // Unggah thumbnail bersifat opsional; kegagalan unggah tidak boleh
        // menggagalkan proses simpan riwayat.
        try {
          final uploadForm = FormData.fromMap({
            'image': MultipartFile.fromBytes(imageBytes, filename: 'scan.jpg'),
          });
          final uploadResponse = await _dio.post(
            '/api/v1/scans/upload-image',
            data: uploadForm,
          );
          final uploadData = uploadResponse.data;
          if (uploadData is Map) {
            imagePath = uploadData['image_path'] as String?;
          }
        } catch (_) {
          imagePath = null;
        }
      }

      final payload = <String, dynamic>{
        'skin_type': result.skinType,
        'confidence': result.confidence,
        'probabilities': result.primaryProbabilities,
      };
      if (imagePath != null) {
        payload['image_path'] = imagePath;
      }
      final response = await _dio.post('/api/v1/scans', data: payload);
      return ScanHistoryItem.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiClient.extractErrorMessage(e);
    }
  }
}
