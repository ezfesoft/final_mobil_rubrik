/// Değerlendirme kriterleri ve puanları
class Evaluation {
  static const Map<String, int> criteria = {
    'Temel Widget Kullanımı': 25,
    'UI/UX Tasarımı': 20,
    'Çoklu Sayfa Desteği': 10,
    'GitHub Teslimi': 15,
    'Sınıf Sunumu': 20,
    'Kod Özgünlüğü': 10,
  };

  static const double gecmeNotu = 50;
  static const double toplamPuan = 100;

  final Map<String, double> scores;
  final String? notes;

  Evaluation({
    Map<String, double>? scores,
    this.notes,
  }) : scores = scores ?? {for (var k in criteria.keys) k: 0};

  double get totalScore =>
      scores.values.fold(0, (sum, v) => sum + v);

  bool get passed => totalScore >= gecmeNotu;

  Map<String, dynamic> toMap() => {
        'scores': scores,
        'totalScore': totalScore,
        'notes': notes ?? '',
        'passed': passed,
      };

  factory Evaluation.fromMap(Map<String, dynamic> map) {
    final rawScores = Map<String, dynamic>.from(map['scores'] ?? {});
    return Evaluation(
      scores: rawScores.map((k, v) => MapEntry(k, (v as num).toDouble())),
      notes: map['notes'] as String?,
    );
  }

  Evaluation copyWith({Map<String, double>? scores, String? notes}) {
    return Evaluation(
      scores: scores ?? Map<String, double>.from(this.scores),
      notes: notes ?? this.notes,
    );
  }
}
