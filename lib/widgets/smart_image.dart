import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Cek apakah string gambar berupa Data URI Base64 (`data:image/...;base64,...`).
bool isDataUriImage(String? value) {
  if (value == null) return false;
  final trimmed = value.trim();
  return trimmed.startsWith('data:image/') && trimmed.contains(';base64,');
}

/// Cache kecil in-memory agar decoding Base64 tidak berulang di setiap frame scroll.
final Map<String, Uint8List> _decodedDataUriCache = <String, Uint8List>{};
const int _maxCacheEntries = 48;

/// Decode string `data:image/...;base64,...` menjadi bytes gambar.
/// Mengembalikan `null` bila format tidak valid.
Uint8List? decodeDataUriImage(String? value) {
  if (!isDataUriImage(value)) return null;
  final trimmed = value!.trim();
  final cached = _decodedDataUriCache[trimmed];
  if (cached != null) return cached;

  try {
    final commaIdx = trimmed.indexOf(',');
    if (commaIdx < 0 || commaIdx + 1 >= trimmed.length) return null;
    final bytes = base64Decode(trimmed.substring(commaIdx + 1));
    if (_decodedDataUriCache.length >= _maxCacheEntries) {
      _decodedDataUriCache.remove(_decodedDataUriCache.keys.first);
    }
    _decodedDataUriCache[trimmed] = bytes;
    return bytes;
  } catch (_) {
    return null;
  }
}

/// Penampil gambar serbaguna yang mendukung URL `https://...` (via CachedNetworkImage)
/// maupun foto terkompresi `data:image/...;base64,...` yang disimpan langsung di RTDB.
class SmartImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget Function(BuildContext context)? placeholderBuilder;
  final Widget Function(BuildContext context)? errorBuilder;

  const SmartImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholderBuilder,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final clean = imageUrl.trim();
    if (clean.isEmpty) {
      return errorBuilder?.call(context) ?? const SizedBox.shrink();
    }

    if (isDataUriImage(clean)) {
      final bytes = decodeDataUriImage(clean);
      if (bytes == null || bytes.isEmpty) {
        return errorBuilder?.call(context) ?? const SizedBox.shrink();
      }
      return Image.memory(
        bytes,
        fit: fit,
        width: width,
        height: height,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) =>
            errorBuilder?.call(context) ?? const SizedBox.shrink(),
      );
    }

    return CachedNetworkImage(
      imageUrl: clean,
      fit: fit,
      width: width,
      height: height,
      placeholder: (context, url) =>
          placeholderBuilder?.call(context) ?? const SizedBox.shrink(),
      errorWidget: (context, url, error) =>
          errorBuilder?.call(context) ?? const SizedBox.shrink(),
    );
  }
}
