class TranslationResult {
  final String id;
  final String sourceText;
  final String translatedText;
  final String sourceLanguage;
  final String targetLanguage;
  final String module; // text, image, audio, video
  final DateTime timestamp;

  TranslationResult({
    required this.id,
    required this.sourceText,
    required this.translatedText,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.module,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceText': sourceText,
        'translatedText': translatedText,
        'sourceLanguage': sourceLanguage,
        'targetLanguage': targetLanguage,
        'module': module,
        'timestamp': timestamp.toIso8601String(),
      };

  factory TranslationResult.fromJson(Map<String, dynamic> json) {
    return TranslationResult(
      id: json['id'] as String,
      sourceText: json['sourceText'] as String,
      translatedText: json['translatedText'] as String,
      sourceLanguage: json['sourceLanguage'] as String,
      targetLanguage: json['targetLanguage'] as String,
      module: json['module'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}
