import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../config/gemini_config.dart';
import 'faq_repository.dart';

const kChatRefuseEn =
    'I can only help with questions about the Hostel Student Wallet app.';
const kChatRefuseAr =
    'أقدر أساعدك فقط بالأسئلة المتعلقة بتطبيق Hostel Student Wallet.';

const kGeminiSystemInstruction =
    'You are the assistant of the Hostel Student Wallet app. Answer ONLY using the provided app information. If the answer is not in it, say you don\'t know and suggest contacting the admin. Reply in the same language as the user\'s question. Keep answers short and clear.';

typedef GeminiAsk = Future<String> Function({
  required String system,
  required String prompt,
});

bool questionIsArabic(String text) =>
    RegExp(r'[\u0600-\u06FF]').hasMatch(text);

class ChatbotService {
  ChatbotService({
    FaqRepository? faq,
    GeminiAsk? geminiAsk,
    http.Client? httpClient,
  })  : _faq = faq ?? FaqRepository(),
        _geminiAsk = geminiAsk,
        _http = httpClient ?? http.Client();

  final FaqRepository _faq;
  final GeminiAsk? _geminiAsk;
  final http.Client _http;

  Future<String> answer(String question) async {
    final arabic = questionIsArabic(question);
    final refuse = arabic ? kChatRefuseAr : kChatRefuseEn;
    final matches = await _faq.search(question);
    if (matches.isEmpty) return refuse;

    try {
      final generated = await (_geminiAsk ?? _callGemini)(
        system: kGeminiSystemInstruction,
        prompt: _prompt(question, matches),
      );
      final text = generated.trim();
      if (text.isEmpty) {
        return matches.first.answer(arabic: arabic);
      }
      return text;
    } catch (_) {
      return matches.first.answer(arabic: arabic);
    }
  }

  String _prompt(String question, List<FaqEntry> matches) {
    final buffer = StringBuffer()
      ..writeln('User question:')
      ..writeln(question)
      ..writeln()
      ..writeln('App information (use only this):');
    for (final entry in matches) {
      buffer
        ..writeln('- EN Q: ${entry.questionEn}')
        ..writeln('  EN A: ${entry.answerEn}')
        ..writeln('  AR Q: ${entry.questionAr}')
        ..writeln('  AR A: ${entry.answerAr}');
    }
    return buffer.toString();
  }

  Future<String> _callGemini({
    required String system,
    required String prompt,
  }) async {
    if (GeminiConfig.hasDartDefineKey) {
      return _callGeminiRest(
        apiKey: GeminiConfig.apiKey,
        model: GeminiConfig.model,
        system: system,
        prompt: prompt,
      );
    }
    if (Firebase.apps.isEmpty) {
      throw StateError('Gemini is not configured');
    }
    final model = FirebaseAI.googleAI().generativeModel(
      model: GeminiConfig.model,
      systemInstruction: Content.system(system),
    );
    final response = await model.generateContent([Content.text(prompt)]);
    final text = response.text?.trim() ?? '';
    if (text.isEmpty) throw StateError('Empty Gemini response');
    return text;
  }

  Future<String> _callGeminiRest({
    required String apiKey,
    required String model,
    required String system,
    required String prompt,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      '$model:generateContent',
    );
    final response = await _http.post(
      uri.replace(queryParameters: {'key': apiKey}),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': system},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.2,
          'maxOutputTokens': 320,
        },
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Gemini HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) throw StateError('Invalid Gemini JSON');
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw StateError('No Gemini candidates');
    }
    final content = candidates.first;
    if (content is! Map) throw StateError('Invalid candidate');
    final inner = content['content'];
    if (inner is! Map) throw StateError('Invalid content');
    final parts = inner['parts'];
    if (parts is! List || parts.isEmpty) throw StateError('No parts');
    final part = parts.first;
    if (part is! Map) throw StateError('Invalid part');
    final text = part['text']?.toString().trim() ?? '';
    if (text.isEmpty) throw StateError('Empty Gemini text');
    return text;
  }
}
