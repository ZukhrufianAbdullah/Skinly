// lib/features/scan/domain/scan_result.dart
// Model domain untuk hasil analisis kulit
import 'dart:math' as math;

class ScanResult {
  final String skinType;
  final Map<String, double> probabilities;
  final Map<String, double> rawProbabilities;
  final double combinationScore;
  final bool isCombination;
  final String ruleVersion;
  final String description;
  final List<RoutineStep> routineMorning;
  final List<RoutineStep> routineNight;
  final List<ProductRecommendation> products;
  final bool isDemo;

  /// Nilai confidence dari server hanya dipakai sebagai fallback jika peta
  /// probabilitas kosong. Nilai yang ditampilkan selalu diturunkan dari skor
  /// probabilitas pada objek hasil ini.
  final double _serverConfidence;

  const ScanResult({
    required this.skinType,
    required double confidence,
    required this.probabilities,
    required this.description,
    required this.routineMorning,
    required this.routineNight,
    required this.products,
    this.rawProbabilities = const {},
    this.combinationScore = 0.0,
    this.isCombination = false,
    this.ruleVersion = 'rule-v3',
    this.isDemo = false,
  }) : _serverConfidence = confidence;

  String get skinTypeLabel {
    switch (skinType.toLowerCase()) {
      case 'normal': return 'Kulit Normal';
      case 'oily': return 'Kulit Berminyak';
      case 'dry': return 'Kulit Kering';
      case 'combination': return 'Kulit Kombinasi';
      default: return skinType;
    }
  }

  int get confidencePercent => (confidence * 100).round();

  int get combinationPercent => (combinationScore.clamp(0.0, 1.0) * 100).round();

  /// Probabilitas kanonik yang dipakai untuk tampilan DAN penyimpanan.
  ///
  /// Gunakan `probabilities` (hasil kalibrasi akhir dari backend) agar angka
  /// di layar hasil persis sama dengan angka yang disimpan ke riwayat.
  /// `rawProbabilities` hanya untuk debug dan tidak boleh dipakai di UI.
  Map<String, double> get primaryProbabilities {
    if (probabilities.isNotEmpty) return probabilities;
    return rawProbabilities;
  }

  /// Tingkat keyakinan selalu diambil dari skor tertinggi pada objek hasil
  /// (single source of truth), bukan nilai acak/terpisah dari server.
  double get confidence {
    final probs = primaryProbabilities;
    if (probs.isEmpty) return _serverConfidence;

    // Pada model lama 3 kelas, 'combination' adalah skor turunan (bukan kelas
    // model) sehingga tidak boleh memenangkan argmax keyakinan.
    final derivedCombination = probs.containsKey('combination') &&
        !rawProbabilities.containsKey('combination') &&
        skinType.toLowerCase() != 'combination';

    final scores = probs.entries
        .where((entry) => !(derivedCombination && entry.key == 'combination'))
        .map((entry) => entry.value)
        .toList();

    if (scores.isEmpty) return _serverConfidence;
    return scores.reduce(math.max);
  }

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    final probRaw = json['probabilities'] as Map<String, dynamic>? ?? {};
    final probs = probRaw.map((k, v) => MapEntry(k, (v as num).toDouble()));

    final rawRaw = json['raw_probabilities'] as Map<String, dynamic>? ?? {};
    final rawProbs = rawRaw.isNotEmpty
        ? rawRaw.map((k, v) => MapEntry(k, (v as num).toDouble()))
        : {
            for (final key in const ['normal', 'oily', 'dry', 'combination'])
              if (probs.containsKey(key)) key: probs[key]!,
          };

    final combinationScore = (json['combination_score'] as num?)?.toDouble() ??
        probs['combination'] ??
        0.0;
    final skinType = json['skin_type'] as String;
    final isCombination = json['is_combination'] as bool? ??
        (rawProbs.containsKey('combination')
            ? skinType.toLowerCase() == 'combination'
            : combinationScore >= 0.5);

    final morningRaw = json['routine'] != null
        ? (json['routine']['morning'] as List? ?? [])
        : (json['routine_morning'] as List? ?? []);
    final nightRaw = json['routine'] != null
        ? (json['routine']['night'] as List? ?? [])
        : (json['routine_night'] as List? ?? []);

    return ScanResult(
      skinType: skinType,
      confidence: (json['confidence'] as num).toDouble(),
      probabilities: probs,
      rawProbabilities: rawProbs,
      combinationScore: combinationScore,
      isCombination: isCombination,
      ruleVersion: json['rule_version'] as String? ?? 'rule-v3',
      description: json['description'] as String? ?? '',
      routineMorning: morningRaw
          .map((e) => RoutineStep.fromJson(e as Map<String, dynamic>))
          .toList(),
      routineNight: nightRaw
          .map((e) => RoutineStep.fromJson(e as Map<String, dynamic>))
          .toList(),
      products: (json['products'] as List? ?? [])
          .map((e) => ProductRecommendation.fromJson(e as Map<String, dynamic>))
          .toList(),
      isDemo: json['demo'] as bool? ?? false,
    );
  }
}

class RoutineStep {
  final String step;
  final String name;
  final String detail;

  const RoutineStep({required this.step, required this.name, required this.detail});

  factory RoutineStep.fromJson(Map<String, dynamic> json) => RoutineStep(
        step: json['step']?.toString() ?? '',
        name: json['name'] as String? ?? '',
        detail: json['detail'] as String? ?? '',
      );
}

class ProductRecommendation {
  final String name;
  final String note;

  const ProductRecommendation({required this.name, required this.note});

  factory ProductRecommendation.fromJson(Map<String, dynamic> json) =>
      ProductRecommendation(
        name: json['name'] as String? ?? '',
        note: json['note'] as String? ?? '',
      );
}
