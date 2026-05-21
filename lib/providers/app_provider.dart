import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import '../models/student.dart';
import '../models/evaluation.dart';
import '../services/pdf_service.dart';

class AppProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final PdfService _pdfService = PdfService();

  List<Student> _students = [];
  Student? _currentStudent;
  Student? _nextStudent;
  bool _isLoading = false;
  bool _isAuthenticated = false;
  String? _error;

  // Getters
  List<Student> get students => _students;
  List<Student> get evaluatedStudents =>
      _students.where((s) => s.evaluated).toList();
  List<Student> get unevaluatedStudents =>
      _students.where((s) => !s.evaluated).toList();
  Student? get currentStudent => _currentStudent;
  Student? get nextStudent => _nextStudent;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get error => _error;
  int get totalStudents => _students.length;
  int get evaluatedCount => evaluatedStudents.length;
  double get classAverage {
    if (evaluatedStudents.isEmpty) return 0;
    return evaluatedStudents
            .fold(0.0, (prev, s) => prev + (s.evaluation?.totalScore ?? 0)) /
        evaluatedStudents.length;
  }

  /// Öğrenci listesini yükle (öncelikle Firestore'dan, yoksa varsayılan liste)
  Future<void> loadStudents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final snapshot = await _firestore.collection('students').get();
      if (snapshot.docs.isNotEmpty) {
        _students = snapshot.docs
            .map((doc) => Student.fromMap(doc.data()))
            .toList();
        _students.sort((a, b) => a.siraNo.compareTo(b.siraNo));
      } else {
        _students = _defaultStudentList();
        await _saveAllStudents();
      }
    } catch (e) {
      // Firestore erişilemezse varsayılan listeyi kullan
      _students = _defaultStudentList();
      _error = 'Firestore bağlantısı yok, yerel liste kullanılıyor.';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Rastgele öğrenci seç (henüz değerlendirilmemişler arasından)
  void pickRandomStudent() {
    final pool = unevaluatedStudents;
    if (pool.isEmpty) {
      _error = 'Tüm öğrenciler değerlendirildi!';
      notifyListeners();
      return;
    }

    // Bir önceki nextStudent'ı current yap, yeni next seç
    if (_nextStudent != null &&
        pool.any((s) => s.studentNo == _nextStudent!.studentNo)) {
      _currentStudent = _nextStudent;
      pool.removeWhere((s) => s.studentNo == _currentStudent!.studentNo);
    } else {
      _currentStudent = (pool..shuffle()).first;
      pool.removeWhere((s) => s.studentNo == _currentStudent!.studentNo);
    }

    if (pool.isNotEmpty) {
      _nextStudent = (pool..shuffle()).first;
    } else {
      _nextStudent = null;
    }

    _error = null;
    notifyListeners();
  }

  /// Puanlamayı kaydet
  Future<void> saveEvaluation(
      String studentNo, Evaluation evaluation, bool katilim) async {
    final index = _students.indexWhere((s) => s.studentNo == studentNo);
    if (index == -1) return;

    _students[index] = _students[index].copyWith(
      evaluation: evaluation,
      katilim: katilim,
      evaluated: true,
      evaluationTime: DateTime.now(),
    );

    // Firestore'a kaydet
    try {
      await _firestore
          .collection('students')
          .doc(studentNo)
          .set(_students[index].toMap());
    } catch (_) {}

    // Current/next temizle
    if (_currentStudent?.studentNo == studentNo) {
      _currentStudent = null;
      _nextStudent = null;
    }

    notifyListeners();
  }

  /// Değerlendirmeyi sil (geri al)
  Future<void> clearEvaluation(String studentNo) async {
    final index = _students.indexWhere((s) => s.studentNo == studentNo);
    if (index == -1) return;

    _students[index] = _students[index].copyWith(
      clearEvaluation: true,
      evaluated: false,
      katilim: false,
    );

    try {
      await _firestore
          .collection('students')
          .doc(studentNo)
          .set(_students[index].toMap());
    } catch (_) {}

    notifyListeners();
  }

  /// GitHub linkini güncelle
  Future<void> updateGithubLink(String studentNo, String link) async {
    final index = _students.indexWhere((s) => s.studentNo == studentNo);
    if (index == -1) return;
    _students[index] = _students[index].copyWith(githubLink: link);
    try {
      await _firestore
          .collection('students')
          .doc(studentNo)
          .update({'githubLink': link});
    } catch (_) {}
    notifyListeners();
  }

  /// CSV'den GitHub linklerini içe aktar
  Future<int> importGithubLinksFromCsv() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (result == null || result.files.isEmpty) return 0;

      final file = result.files.first;
      final csvData = const CsvToListConverter().convert(
        utf8.decode(file.bytes!),
      );

      int count = 0;
      for (int i = 1; i < csvData.length; i++) {
        if (csvData[i].length < 3) continue;
        final studentNo = csvData[i][0].toString().trim();
        final link = csvData[i][2].toString().trim();

        final index =
            _students.indexWhere((s) => s.studentNo == studentNo);
        if (index != -1 && link.isNotEmpty) {
          _students[index] = _students[index].copyWith(githubLink: link);
          count++;
        }
      }

      if (count > 0) {
        await _saveAllStudents();
      }

      return count;
    } catch (e) {
      _error = 'CSV içe aktarma hatası: $e';
      notifyListeners();
      return 0;
    }
  }

  /// Tüm öğrencilerin puanlarını CSV olarak dışa aktar
  Future<String> exportAllScoresToCsv() async {
    final rows = <List<String>>[
      [
        'Sıra No',
        'Öğrenci No',
        'Ad Soyad',
        'Katılım',
        'Vize (%40)',
        ...Evaluation.criteria.keys,
        'Final (%60)',
        'Ders Notu',
        'Harf',
        'GitHub'
      ],
    ];

    for (final s in _students) {
      rows.add([
        s.siraNo.toString(),
        s.studentNo,
        s.fullName,
        s.katilim ? 'Katıldı' : 'Katılmadı',
        s.vizeNotuEffective.toStringAsFixed(0),
        ...Evaluation.criteria.keys.map((k) =>
            (s.evaluation?.scores[k]?.toStringAsFixed(0) ?? '-')),
        s.evaluated ? s.evaluation!.totalScore.toStringAsFixed(0) : '-',
        s.evaluated ? s.dersNotu.toStringAsFixed(1) : '-',
        s.evaluated ? s.harfNotu : '-',
        s.githubLink ?? '',
      ]);
    }

    return const ListToCsvConverter().convert(rows);
  }

  /// Tek öğrenci için PDF karne oluştur
  Future<List<int>> generateStudentReportPdf(Student student) async {
    return await _pdfService.generateSingleReport(student);
  }

  /// Tüm öğrenciler için toplu PDF oluştur
  Future<List<int>> generateAllReportsPdf() async {
    return await _pdfService.generateAllReports(_students);
  }

  /// Tüm öğrencileri Firestore'a kaydet
  Future<void> _saveAllStudents() async {
    try {
      final batch = _firestore.batch();
      for (final student in _students) {
        batch.set(
          _firestore.collection('students').doc(student.studentNo),
          student.toMap(),
        );
      }
      await batch.commit();
    } catch (_) {}
  }

  /// Şifre doğrulama
  bool authenticate(String password) {
    _isAuthenticated = password == 'sebin28';
    if (!_isAuthenticated) {
      _error = 'Hatalı şifre!';
    } else {
      _error = null;
    }
    notifyListeners();
    return _isAuthenticated;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Varsayılan öğrenci listesi (PDF + vize CSV birleşimi)
  /// Format: [siraNo, studentNo, ad, soyad, vizeNotu]
  /// vizeNotu = -1 ise sınava girmedi
  List<Student> _defaultStudentList() {
    const data = [
      [1, '254602034', 'ANIL', 'UYSAL', 42],
      [2, '254602025', 'ARDA', 'TOPKAYA', 86],
      [3, '254602047', 'ASLI', 'SİVRİ', 82],
      [4, '254602017', 'BATUHAN TALHA', 'AYDIN', 55],
      [5, '254602033', 'BUSENUR', 'BAYAZİT', 20],
      [6, '254602057', 'DİYAR', 'EKİNCİ', 10],
      [7, '254602045', 'EDANUR', 'BAYAZİT', 50],
      [8, '254602026', 'EFE', 'AKARSU', 45],
      [9, '254602001', 'ELİF SUDE', 'BAYRAM', 60],
      [10, '254602008', 'EMİRKAN', 'TEKİN', 56],
      [11, '254602037', 'EZGİ', 'SAKLI', 47],
      [12, '254602029', 'HAMZA', 'ÖZER', 45],
      [13, '254602030', 'HATİCE NUR', 'CAN', 34],
      [14, '254602004', 'HÜSEYİN', 'ASKAR', 34],
      [15, '254602024', 'İSA', 'BABA', 36],
      [16, '254602014', 'İSMAİL BUĞRA', 'TURGUT', 33],
      [17, '254602054', 'KADER', 'TAHTACI', 22],
      [18, '254602055', 'KAZIM', 'AYDIN', 33],
      [19, '254602015', 'MİRAY', 'AKGÜN', 42],
      [20, '254602011', 'MUHAMMED ALİ', 'ŞENSÖZ', 80],
      [21, '254602022', 'MUHAMMED HAKTAN', 'GÜLTEKİN', 48],
      [22, '254602046', 'MUHAMMET', 'AKÇAY', 41],
      [23, '254602005', 'MUSA', 'ÖZTÜRK', 45],
      [24, '254602020', 'NURSENA', 'YILMAZ', 42],
      [25, '234602043', 'ONUR', 'KEFLİOĞLU', -1],
      [26, '254602032', 'RECEP', 'SAĞLIK', 48],
      [27, '244602015', 'RUMEYSA', 'PAKSOY', 54],
      [28, '254602050', 'SEHER', 'DEMİR', 25],
      [29, '254602035', 'SEMANUR', 'KARACA', 30],
      [30, '254602016', 'SÜMEYE', 'TİLER', 14],
      [31, '254602031', 'ÜMRA', 'ÇAVUŞOĞLU', 24],
      [32, '254602002', 'YUNUS', 'ETİRLİ', 18],
      [33, '254602027', 'YUSUF ALPER', 'YILDIZ', 38],
      [34, '254602003', 'YUSUF KERİM', 'DUMANLI', 56],
    ];

    return data.map((d) {
      return Student(
        siraNo: d[0] as int,
        studentNo: d[1] as String,
        ad: d[2] as String,
        soyad: d[3] as String,
        vizeNotu: (d[4] as int).toDouble(),
      );
    }).toList();
  }
}
