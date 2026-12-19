import 'dart:convert';

import 'package:flutter/services.dart';

class FaqEntry {
  const FaqEntry({
    required this.id,
    required this.keywordsAr,
    required this.keywordsEn,
    required this.questionAr,
    required this.questionEn,
    required this.answerAr,
    required this.answerEn,
  });

  final String id;
  final List<String> keywordsAr;
  final List<String> keywordsEn;
  final String questionAr;
  final String questionEn;
  final String answerAr;
  final String answerEn;

  factory FaqEntry.fromJson(Map<String, dynamic> json) {
    List<String> words(dynamic raw) {
      if (raw is! List) return const [];
      return [
        for (final item in raw)
          if (item != null && item.toString().trim().isNotEmpty)
            item.toString().trim().toLowerCase(),
      ];
    }

    return FaqEntry(
      id: json['id']?.toString() ?? '',
      keywordsAr: words(json['keywords_ar']),
      keywordsEn: words(json['keywords_en']),
      questionAr: json['question_ar']?.toString() ?? '',
      questionEn: json['question_en']?.toString() ?? '',
      answerAr: json['answer_ar']?.toString() ?? '',
      answerEn: json['answer_en']?.toString() ?? '',
    );
  }

  String answer({required bool arabic}) => arabic ? answerAr : answerEn;
}

class FaqRepository {
  FaqRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  List<FaqEntry>? _cache;

  static const assetPath = 'assets/faq.json';

  Future<List<FaqEntry>> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      _cache = const [];
      return _cache!;
    }
    _cache = [
      for (final row in decoded)
        if (row is Map)
          FaqEntry.fromJson(row.map((k, v) => MapEntry(k.toString(), v))),
    ];
    return _cache!;
  }

  Future<List<FaqEntry>> search(String question) async {
    final q = _norm(question);
    if (q.isEmpty) return const [];
    final all = await load();
    final scored = <({FaqEntry entry, int score})>[];
    for (final entry in all) {
      final score = _score(q, entry);
      if (score > 0) scored.add((entry: entry, score: score));
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return [for (final row in scored.take(4)) row.entry];
  }

  int _score(String q, FaqEntry entry) {
    var n = 0;
    for (final key in [...entry.keywordsEn, ...entry.keywordsAr]) {
      if (key.isEmpty) continue;
      if (q.contains(key)) n += key.length > 4 ? 2 : 1;
    }
    final qn = _norm(entry.questionEn);
    final qa = _norm(entry.questionAr);
    if (qn.isNotEmpty && q.contains(qn)) n += 5;
    if (qa.isNotEmpty && q.contains(qa)) n += 5;
    return n;
  }

  static String _norm(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s\u0600-\u06FF]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
