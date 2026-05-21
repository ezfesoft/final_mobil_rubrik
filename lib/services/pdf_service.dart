import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/student.dart';
import '../models/evaluation.dart';

class PdfService {
  static const _primaryColor = PdfColor.fromInt(0xFF0f3460);
  static const _accentColor = PdfColor.fromInt(0xFFe94560);
  static const _passColor = PdfColor.fromInt(0xFF2d6a4f);
  static const _failColor = PdfColor.fromInt(0xFFc1121f);

  pw.Font? _font;
  pw.Font? _fontBold;

  /// Fontları yükle (bir kez)
  Future<void> _loadFonts() async {
    if (_font != null) return;
    final regularBytes = await rootBundle.load('assets/fonts/Arial.ttf');
    final boldBytes = await rootBundle.load('assets/fonts/Arial_Bold.ttf');
    _font = pw.Font.ttf(regularBytes.buffer.asByteData());
    _fontBold = pw.Font.ttf(boldBytes.buffer.asByteData());
  }

  pw.TextStyle _style({double? fontSize, PdfColor? color, bool bold = false, pw.FontStyle? fontStyle}) {
    return pw.TextStyle(
      font: bold ? _fontBold : _font,
      fontSize: fontSize,
      color: color,
      fontStyle: fontStyle,
    );
  }

  /// Tek öğrenci için A4 karne PDF'i oluştur
  Future<List<int>> generateSingleReport(Student student) async {
    await _loadFonts();
    final pdf = pw.Document(
      title: '${student.fullName} - Değerlendirme Karnesi',
      author: 'Mobil Programlama',
    );

    pdf.addPage(
      await _buildReportPage(student),
    );

    return await pdf.save();
  }

  /// Tüm öğrencileri tek PDF'te topla
  Future<List<int>> generateAllReports(List<Student> students) async {
    await _loadFonts();
    final pdf = pw.Document(
      title: 'Mobil Programlama - Tüm Öğrenci Değerlendirmeleri',
      author: 'Mobil Programlama',
    );

    // Özet sayfası
    pdf.addPage(_buildSummaryPage(students));

    // Her öğrenci için karne
    for (final student in students) {
      if (student.evaluated) {
        pdf.addPage(await _buildReportPage(student));
      }
    }

    return await pdf.save();
  }

  /// Karne sayfası
  Future<pw.Page> _buildReportPage(Student student) async {
    final eval = student.evaluation;
    final totalScore = eval?.totalScore ?? 0;
    final passed = eval?.passed ?? false;

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Başlık
            pw.Center(
              child: pw.Column(
                children: [
                  pw.Text(
                    'Mobil Programlama',
                    style: _style(fontSize: 14, color: _primaryColor, bold: true),
                  ),
                  pw.Text(
                    'Final Ödevi Değerlendirme Karnesi',
                    style: _style(fontSize: 20, bold: true, color: _primaryColor),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    '2025-2026 Bahar Dönemi',
                    style: _style(fontSize: 10, color: PdfColors.grey),
                  ),
                ],
              ),
            ),
            pw.Divider(color: _accentColor, thickness: 2),
            pw.SizedBox(height: 16),

            // Öğrenci Bilgileri
            _buildInfoRow('Öğrenci No', student.studentNo),
            _buildInfoRow('Ad Soyad', student.fullName),
            _buildInfoRow('Sıra No', student.siraNo.toString()),
            _buildInfoRow('Vize (%40)',
                student.vizeNotu >= 0 ? student.vizeNotu.toStringAsFixed(0) : 'Girmedi'),
            _buildInfoRow('GitHub', student.githubLink ?? '-'),
            _buildInfoRow('Katılım', student.katilim ? 'Katıldı' : 'Katılmadı'),
            pw.SizedBox(height: 16),
            pw.Divider(),
            pw.SizedBox(height: 12),

            // Puanlama Tablosu
            pw.Text(
              'Değerlendirme Kriterleri',
              style: _style(fontSize: 14, bold: true, color: _primaryColor),
            ),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(5),
                1: const pw.FlexColumnWidth(1),
                2: const pw.FlexColumnWidth(1),
              },
              children: [
                _tableHeader(['Kriter', 'Max', 'Puan']),
                ...Evaluation.criteria.entries.map((e) {
                  final score = eval?.scores[e.key] ?? 0;
                  return pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(e.key, style: _style(fontSize: 10)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Center(
                          child: pw.Text(
                            e.value.toString(),
                            style: _style(fontSize: 10),
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Center(
                          child: pw.Text(
                            eval != null ? score.toStringAsFixed(0) : '-',
                            style: _style(
                              fontSize: 11,
                              bold: true,
                              color: eval != null ? _primaryColor : PdfColors.grey,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
            pw.SizedBox(height: 16),

            // Toplam & Sonuç
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: passed ? PdfColors.green50 : PdfColors.red50,
                border: pw.Border.all(
                  color: passed ? _passColor : _failColor,
                  width: 2,
                ),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'FİNAL: ${eval != null ? totalScore.toStringAsFixed(0) : "-"}/100',
                        style: _style(
                          fontSize: 14,
                          bold: true,
                          color: _primaryColor,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'DERS NOTU: ${student.dersNotu.toStringAsFixed(1)} (${student.harfNotu})',
                        style: _style(
                          fontSize: 12,
                          color: student.dersNotu >= 50 ? _passColor : _failColor,
                        ),
                      ),
                    ],
                  ),
                  pw.Text(
                    eval != null
                        ? (student.dersNotu >= 50 ? '✔ GEÇTİ' : '✘ KALDI')
                        : 'Değerlendirilmedi',
                    style: _style(
                      fontSize: 16,
                      bold: true,
                      color: student.dersNotu >= 50 ? _passColor : _failColor,
                    ),
                  ),
                ],
              ),
            ),

            if (eval?.notes != null && eval!.notes!.isNotEmpty) ...[
              pw.SizedBox(height: 12),
              pw.Text(
                'Notlar: ${eval.notes}',
                style: _style(fontSize: 10, fontStyle: pw.FontStyle.italic),
              ),
            ],

            pw.Spacer(),
            pw.Divider(),
            pw.Center(
              child: pw.Text(
                'Değerlendirme Tarihi: ${_formatDate(student.evaluationTime ?? DateTime.now())}',
                style: _style(fontSize: 8, color: PdfColors.grey),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Özet sayfası
  pw.Page _buildSummaryPage(List<Student> students) {
    final evaluated = students.where((s) => s.evaluated).toList();
    final avg = evaluated.isEmpty
        ? 0.0
        : evaluated.fold(0.0, (sum, s) => sum + (s.evaluation!.totalScore)) /
            evaluated.length;
    final passed = evaluated.where((s) => s.evaluation!.passed).length;
    final failed = evaluated.length - passed;

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
              child: pw.Text(
                'Mobil Programlama - Final Ödevi\nDeğerlendirme Özeti',
                style: _style(
                  fontSize: 20,
                  bold: true,
                  color: _primaryColor,
                ),
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.SizedBox(height: 16),

            // Özet istatistikler
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _statBox('Toplam Öğrenci', students.length.toString(), _primaryColor),
                _statBox('Değerlendirilen', evaluated.length.toString(), _primaryColor),
                _statBox('Geçen', passed.toString(), _passColor),
                _statBox('Kalan', failed.toString(), _failColor),
                _statBox('Ortalama', avg.toStringAsFixed(1), _primaryColor),
                _statBox('Geçme Notu', '50', _accentColor),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Divider(),
            pw.SizedBox(height: 8),

            // Tüm öğrenciler tablosu
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(1),
                3: const pw.FlexColumnWidth(1),
                4: const pw.FlexColumnWidth(1),
                5: const pw.FlexColumnWidth(1),
              },
              children: [
                _tableHeader(
                    ['No', 'Ad Soyad', 'Katılım', 'Final', 'Ders N.', 'Sonuç']),
                ...students.map((s) {
                  final puan = s.evaluated
                      ? s.evaluation!.totalScore.toStringAsFixed(0)
                      : '-';
                  final dersN = s.evaluated
                      ? s.dersNotu.toStringAsFixed(1)
                      : '-';
                  final sonuc = s.evaluated
                      ? (s.dersNotu >= 50 ? 'Geçti' : 'Kaldı')
                      : '-';
                  return pw.TableRow(
                    children: [
                      _cell(s.siraNo.toString()),
                      _cell(s.fullName),
                      _cell(s.katilim ? '✓' : ''),
                      _cell(puan),
                      _cell(dersN),
                      _cell(sonuc),
                    ],
                  );
                }),
              ],
            ),
          ],
        );
      },
    );
  }

  // Yardımcı widget'lar
  pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 100,
            child: pw.Text(
              '$label:',
              style: _style(
                bold: true,
                fontSize: 11,
                color: _primaryColor,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(value, style: _style(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  pw.TableRow _tableHeader(List<String> titles) {
    return pw.TableRow(
      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
      children: titles
          .map((t) => pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  t,
                  style: _style(
                    fontSize: 9,
                    bold: true,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ))
          .toList(),
    );
  }

  pw.Widget _cell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: _style(fontSize: 8),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _statBox(String label, String value, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: color, width: 1.5),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: _style(
              fontSize: 20,
              bold: true,
              color: color,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            label,
            style: _style(fontSize: 8, color: PdfColors.grey600),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
