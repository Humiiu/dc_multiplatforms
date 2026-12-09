import 'dart:typed_data';

import 'package:dc_multiplatforms/services/image_upload_service.dart';
import 'package:dc_multiplatforms/widgets/smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SmartImage & ImageUploadService helpers', () {
    test('detectMimeType mengenali JPEG, PNG, dan WebP dari magic bytes', () {
      expect(
        ImageUploadService.detectMimeType(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])),
        'image/jpeg',
      );
      expect(
        ImageUploadService.detectMimeType(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47])),
        'image/png',
      );
      expect(
        ImageUploadService.detectMimeType(
          Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50]),
        ),
        'image/webp',
      );
    });

    test('encodeBytesToDataUri dan decodeDataUriImage roundtrip akurat', () {
      final raw = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3, 4]);
      final uri = ImageUploadService.encodeBytesToDataUri(raw);

      expect(isDataUriImage(uri), isTrue);
      expect(isDataUriImage('https://example.com/foto.jpg'), isFalse);
      expect(isDataUriImage(''), isFalse);

      final decoded = decodeDataUriImage(uri);
      expect(decoded, equals(raw));
    });

    test('decodeDataUriImage mengembalikan null untuk string tidak valid', () {
      expect(decodeDataUriImage('https://example.com/a.jpg'), isNull);
      expect(decodeDataUriImage('data:image/png;base64,!!!invalid!!!'), isNull);
    });
  });
}
