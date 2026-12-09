import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

final imageUploadServiceProvider =
    Provider<ImageUploadService>((ref) => ImageUploadService());

/// Layanan pemrosesan foto (profil & menu) yang 100% kompatibel dengan Spark Plan
/// tanpa memerlukan Firebase Storage / Blaze billing.
/// Foto otomatis diperkecil dan diubah menjadi Data URI (`data:image/...;base64,...`)
/// agar tersimpan ringan langsung di Firebase Realtime Database.
class ImageUploadService {
  final ImagePicker _picker = ImagePicker();

  /// Batas ukuran mentah sebelum downscale otomatis (180 KB).
  static const int _maxDirectBytes = 180 * 1024;

  /// Batas keras ukuran akhir Data URI (450 KB bytes mentah).
  static const int _maxFinalBytes = 450 * 1024;

  /// Pilih foto profil dari kamera/galeri lalu konversi ke Data URI terkompresi.
  Future<String?> pickAndUpload(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 420,
        maxHeight: 420,
        imageQuality: 68,
      );
      if (picked == null) return null;
      return await _encodePickedFile(picked, targetWidth: 320);
    } catch (e) {
      debugPrint('[ImageUploadService] pickAndUpload error: $e');
      rethrow;
    }
  }

  /// Hapus foto profil (no-op untuk Data URI karena data foto dihapus langsung di RTDB).
  Future<bool> deleteProfilePhoto(String uid) async {
    return true;
  }

  /// Pilih foto lauk menu dari galeri/file laptop lalu konversi ke Data URI terkompresi.
  Future<String?> pickAndUploadMenuPhoto(String slug) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 480,
        maxHeight: 480,
        imageQuality: 68,
      );
      if (picked == null) return null;
      return await _encodePickedFile(picked, targetWidth: 360);
    } catch (e) {
      debugPrint('[ImageUploadService] pickAndUploadMenuPhoto error: $e');
      rethrow;
    }
  }

  /// Deteksi MIME gambar dari magic bytes header.
  static String detectMimeType(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  /// Encode raw bytes + MIME menjadi Data URI standar.
  static String encodeBytesToDataUri(Uint8List bytes, {String? mimeType}) {
    final mime = mimeType ?? detectMimeType(bytes);
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  Future<String> _encodePickedFile(
    XFile picked, {
    required int targetWidth,
  }) async {
    Uint8List bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('File gambar kosong atau tidak dapat dibaca.');
    }

    // Jika file sudah ringan (<= 180 KB, misal hasil kompresi Android/iOS atau web JPG kecil),
    // langsung pakai bytes asli dengan MIME aslinya agar ukuran paling hemat.
    if (bytes.length <= _maxDirectBytes) {
      return encodeBytesToDataUri(bytes);
    }

    // Pada Flutter Web, image_picker kadang mengembalikan resolusi asli.
    // Perkecil dimensi via dart:ui codec agar ukuran tetap ringan di RTDB.
    Uint8List resized = await _downscaleToPng(bytes, targetWidth: targetWidth);
    if (resized.length > _maxFinalBytes) {
      resized = await _downscaleToPng(bytes, targetWidth: 240);
    }

    // Pilih yang lebih kecil antara hasil resize atau file asli
    if (resized.isNotEmpty && resized.length < bytes.length) {
      return encodeBytesToDataUri(resized, mimeType: 'image/png');
    }

    if (bytes.length > _maxFinalBytes * 2) {
      throw Exception(
        'Ukuran foto terlalu besar. Pilih foto di bawah 1 MB atau tempel link URL gambar.',
      );
    }
    return encodeBytesToDataUri(bytes);
  }

  Future<Uint8List> _downscaleToPng(
    Uint8List sourceBytes, {
    required int targetWidth,
  }) async {
    ui.Codec? codec;
    ui.Image? image;
    try {
      codec = await ui.instantiateImageCodec(
        sourceBytes,
        targetWidth: targetWidth,
      );
      final frame = await codec.getNextFrame();
      image = frame.image;
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return sourceBytes;
      return byteData.buffer.asUint8List();
    } catch (e) {
      debugPrint('[ImageUploadService] downscale fallback: $e');
      return sourceBytes;
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }
}
