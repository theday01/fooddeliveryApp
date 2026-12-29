import 'dart:typed_data';

import 'package:image/image.dart' as img;

class CompressedImageResult {
  const CompressedImageResult({
    required this.bytes,
    required this.originalBytes,
    required this.compressedBytes,
  });

  final Uint8List bytes;
  final int originalBytes;
  final int compressedBytes;

  int get savedPercent {
    if (originalBytes <= 0) return 0;
    final pct = ((originalBytes - compressedBytes) / originalBytes * 100).round();
    return pct.clamp(0, 99);
  }

  String get summaryText {
    String fmt(int b) {
      if (b >= 1024 * 1024) return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
      return '${(b / 1024).round()} KB';
    }

    return '${fmt(originalBytes)} ← ${fmt(compressedBytes)} (-$savedPercent%)';
  }
}

/// Aggressive on-device image compression before uploading to Supabase Storage.
/// Shrinks 3–8 MB camera photos down to ~45–160 KB JPEG so uploads are ultra-fast
/// and storage scales comfortably to large numbers of users.
class ImageCompressor {
  ImageCompressor._();

  static CompressedImageResult compressMealPhoto(Uint8List input) {
    return _compress(input, maxDimension: 900, quality: 58);
  }

  static CompressedImageResult compressLogo(Uint8List input) {
    return _compress(input, maxDimension: 480, quality: 62);
  }

  static CompressedImageResult compressCover(Uint8List input) {
    return _compress(input, maxDimension: 1200, quality: 60);
  }

  static CompressedImageResult compressReceipt(Uint8List input) {
    // Keep receipts readable while still shrinking drastically (typically 80–93% smaller).
    return _compress(input, maxDimension: 1280, quality: 66);
  }

  static CompressedImageResult _compress(
    Uint8List input, {
    required int maxDimension,
    required int quality,
  }) {
    try {
      final decoded = img.decodeImage(input);
      if (decoded == null) {
        return CompressedImageResult(
          bytes: input,
          originalBytes: input.length,
          compressedBytes: input.length,
        );
      }

      final baked = img.bakeOrientation(decoded);
      img.Image resized = baked;
      if (baked.width > maxDimension || baked.height > maxDimension) {
        if (baked.width >= baked.height) {
          resized = img.copyResize(
            baked,
            width: maxDimension,
            interpolation: img.Interpolation.linear,
          );
        } else {
          resized = img.copyResize(
            baked,
            height: maxDimension,
            interpolation: img.Interpolation.linear,
          );
        }
      }

      var encoded = Uint8List.fromList(img.encodeJpg(resized, quality: quality));

      // Second pass if still > 220 KB (e.g. dense high-frequency photo)
      if (encoded.length > 220 * 1024 && quality > 42) {
        encoded = Uint8List.fromList(
          img.encodeJpg(resized, quality: (quality - 16).clamp(38, 60)),
        );
      }

      // Only use compressed bytes if actually smaller
      final best = encoded.length < input.length ? encoded : input;
      return CompressedImageResult(
        bytes: best,
        originalBytes: input.length,
        compressedBytes: best.length,
      );
    } catch (_) {
      return CompressedImageResult(
        bytes: input,
        originalBytes: input.length,
        compressedBytes: input.length,
      );
    }
  }
}
