import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';

import 'ocr_service.dart';

/// Video processing service: extracts representative frames and performs OCR.
class VideoService {
  static const List<int> _frameOffsetsMs = <int>[500, 1500, 3000, 5000];

  final OcrService _ocrService;

  VideoService({OcrService? ocrService})
    : _ocrService = ocrService ?? OcrService();

  /// Extract text from a video file.
  Future<String> extractTextFromVideo(
    String videoPath, {
    String? sourceLanguageCode,
  }) async {
    final file = File(videoPath);
    if (!await file.exists()) {
      throw VideoProcessingException('Selected video file was not found.');
    }

    final tempDir = await getTemporaryDirectory();
    final extractedSections = <String>[];

    for (final offset in _frameOffsetsMs) {
      final thumbnailPath = await VideoThumbnail.thumbnailFile(
        video: videoPath,
        thumbnailPath: tempDir.path,
        imageFormat: ImageFormat.PNG,
        quality: 85,
        timeMs: offset,
      );

      if (thumbnailPath == null) {
        continue;
      }

      try {
        final text = await _ocrService.extractTextFromPath(
          thumbnailPath,
          sourceLanguageCode: sourceLanguageCode,
        );
        final normalized = _normalizeOcrText(text);
        if (normalized.isNotEmpty) {
          extractedSections.add(normalized);
        }
      } finally {
        await _deleteIfExists(thumbnailPath);
      }
    }

    final merged = _mergeDeduplicatedSections(extractedSections);
    if (merged.isEmpty) {
      throw VideoProcessingException(
        'No readable text detected in sampled video frames.',
      );
    }

    return merged;
  }

  /// Process a single frame image extracted from a video.
  /// Use this as a workaround until FFmpeg integration is available.
  Future<String> extractTextFromFrame(
    File frameImage, {
    String? sourceLanguageCode,
  }) async {
    return _ocrService.extractTextFromImage(
      frameImage,
      sourceLanguageCode: sourceLanguageCode,
    );
  }

  String _normalizeOcrText(String text) {
    return text
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((line) => line.isNotEmpty)
        .join('\n');
  }

  String _mergeDeduplicatedSections(List<String> sections) {
    final seen = <String>{};
    final mergedLines = <String>[];

    for (final section in sections) {
      for (final line in section.split('\n')) {
        final normalized = line.trim().toLowerCase();
        if (normalized.isEmpty || seen.contains(normalized)) {
          continue;
        }

        seen.add(normalized);
        mergedLines.add(line.trim());
      }
    }

    return mergedLines.join('\n');
  }

  Future<void> _deleteIfExists(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  void dispose() {
    _ocrService.dispose();
  }
}

class VideoProcessingException implements Exception {
  final String message;
  VideoProcessingException(this.message);

  @override
  String toString() => message;
}
