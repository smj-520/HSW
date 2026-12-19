class GeminiConfig {
  GeminiConfig._();

  static const apiKey = String.fromEnvironment('GEMINI_API_KEY');

  static const model = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.0-flash',
  );

  static bool get hasDartDefineKey => apiKey.trim().isNotEmpty;
}
