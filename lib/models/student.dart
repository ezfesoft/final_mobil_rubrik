import 'evaluation.dart';

class Student {
  final int siraNo;
  final String studentNo;
  final String ad;
  final String soyad;
  final String? githubLink;
  final bool katilim;
  final Evaluation? evaluation;
  final DateTime? evaluationTime;
  final bool evaluated;
  final double vizeNotu; // -1 = girmedi
  final bool devamli; // Devam durumu

  Student({
    required this.siraNo,
    required this.studentNo,
    required this.ad,
    required this.soyad,
    this.githubLink,
    this.katilim = false,
    this.evaluation,
    this.evaluationTime,
    this.evaluated = false,
    this.vizeNotu = -1,
    this.devamli = true,
  });

  String get fullName => '$ad $soyad';

  /// Vize notu (girmediyse 0 sayılır)
  double get vizeNotuEffective => vizeNotu < 0 ? 0 : vizeNotu;

  /// Ders notu: %40 vize + %60 final
  double get dersNotu {
    if (!evaluated || evaluation == null) return 0;
    return (vizeNotuEffective * 0.4) + (evaluation!.totalScore * 0.6);
  }

  /// Harf notu hesapla
  String get harfNotu {
    final dn = dersNotu;

    if (!evaluated) return '-';

    // Devamsız
    if (dn == 0) return 'D';

    if (dn >= 90) return 'AA';
    if (dn >= 80) return 'BA';
    if (dn >= 70) return 'BB';
    if (dn >= 60) return 'CB';
    if (dn >= 50) return 'CC';
    if (dn >= 45) return 'DC';
    if (dn >= 40) return 'DD';
    if (dn >= 30) return 'FD';

    return 'FF';
  }

  Map<String, dynamic> toMap() => {
    'siraNo': siraNo,
    'studentNo': studentNo,
    'ad': ad,
    'soyad': soyad,
    'githubLink': githubLink ?? '',
    'katilim': katilim,
    'evaluation': evaluation?.toMap(),
    'evaluationTime': evaluationTime?.toIso8601String(),
    'evaluated': evaluated,
    'vizeNotu': vizeNotu,
    'devamli': devamli,
  };

  factory Student.fromMap(Map<String, dynamic> map) {
    return Student(
      siraNo: map['siraNo'] as int? ?? 0,
      studentNo: map['studentNo'] as String? ?? '',
      ad: map['ad'] as String? ?? '',
      soyad: map['soyad'] as String? ?? '',
      githubLink: map['githubLink'] as String?,
      katilim: map['katilim'] as bool? ?? false,
      evaluation: map['evaluation'] != null
          ? Evaluation.fromMap(Map<String, dynamic>.from(map['evaluation']))
          : null,
      evaluationTime: map['evaluationTime'] != null
          ? DateTime.tryParse(map['evaluationTime'] as String)
          : null,
      evaluated: map['evaluated'] as bool? ?? false,
      vizeNotu: (map['vizeNotu'] as num?)?.toDouble() ?? -1,
      devamli: map['devamli'] as bool? ?? true,
    );
  }

  Student copyWith({
    int? siraNo,
    String? studentNo,
    String? ad,
    String? soyad,
    String? githubLink,
    bool? katilim,
    Evaluation? evaluation,
    DateTime? evaluationTime,
    bool? evaluated,
    bool clearEvaluation = false,
    double? vizeNotu,
    bool? devamli,
  }) {
    return Student(
      siraNo: siraNo ?? this.siraNo,
      studentNo: studentNo ?? this.studentNo,
      ad: ad ?? this.ad,
      soyad: soyad ?? this.soyad,
      githubLink: githubLink ?? this.githubLink,
      katilim: katilim ?? this.katilim,
      evaluation: clearEvaluation ? null : (evaluation ?? this.evaluation),
      evaluationTime: clearEvaluation
          ? null
          : (evaluationTime ?? this.evaluationTime),
      evaluated: evaluated ?? this.evaluated,
      vizeNotu: vizeNotu ?? this.vizeNotu,
      devamli: devamli ?? this.devamli,
    );
  }
}
