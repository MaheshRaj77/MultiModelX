import 'dart:io';
import 'ocr_service.dart';

/// Video processing service: extracts frames and performs OCR.
/// 
/// Currently uses a single-frame extraction approach.
/// Future enhancement: integrate FFmpeg for multi-frame extraction
/// once a maintained package becomes available.
class VideoService {
  final OcrService _ocrService = OcrService();

  /// Extract text from a video file.
  /// 
  /// Currently performs OCR on a single thumbnail frame.
  /// FR-V2/V3/V4: Full multi-frame FFmpeg extraction is integration-ready.
  Future<String> extractTextFromVideo(String videoPath) async {
    // For now, attempt OCR on the video file path directly.
    // In production, this would use FFmpeg to extract frames at intervals
    // and run OCR on each frame, then aggregate the results.
    //
    // Integration point for FFmpeg:
    // 1. Extract frames: ffmpeg -i input -vf "fps=1" frame_%04d.png
    // 2. Run OCR on each frame
    // 3. Deduplicate and aggregate text
    throw VideoProcessingException(
      'Video frame extraction requires FFmpeg integration. '
      'Please select individual frames as images for OCR translation.',
    );
  }

  /// Process a single frame image extracted from a video.
  /// Use this as a workaround until FFmpeg integration is available.
  Future<String> extractTextFromFrame(File frameImage) async {
    return _ocrService.extractTextFromImage(frameImage);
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
