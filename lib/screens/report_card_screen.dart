import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import '../models/student.dart';
import '../models/evaluation.dart';
import '../providers/app_provider.dart';

class ReportCardScreen extends StatelessWidget {
  final Student student;

  const ReportCardScreen({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final eval = student.evaluation;
    final totalScore = eval?.totalScore ?? 0;
    final passed = eval?.passed ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Öğrenci Karnesi'),
        backgroundColor: passed ? const Color(0xFF2d6a4f) : const Color(0xFFc1121f),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Sonuç Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: passed
                      ? [const Color(0xFF2d6a4f), const Color(0xFF52b788)]
                      : [const Color(0xFFc1121f), const Color(0xFFe76f51)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    passed ? Icons.check_circle : Icons.cancel,
                    size: 60,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    passed ? 'GEÇTİ' : 'KALDI',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ders Notu: ${student.dersNotu.toStringAsFixed(1)} (${student.harfNotu})',
                    style: const TextStyle(fontSize: 20, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Vize: ${student.vizeNotuEffective.toStringAsFixed(0)} (%40) + Final: ${totalScore.toStringAsFixed(0)} (%60)',
                    style: const TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Öğrenci Bilgileri
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoRow('Öğrenci No', student.studentNo),
                    _infoRow('Ad Soyad', student.fullName),
                    _infoRow('Sıra No', student.siraNo.toString()),
                    _infoRow('Vize (%40)',
                        student.vizeNotu >= 0 ? student.vizeNotu.toStringAsFixed(0) : 'Girmedi'),
                    _infoRow('Katılım', student.katilim ? 'Katıldı ✓' : 'Katılmadı ✗'),
                    if (student.githubLink != null &&
                        student.githubLink!.isNotEmpty)
                      _infoRow('GitHub', student.githubLink!),
                    if (student.evaluationTime != null)
                      _infoRow(
                        'Değerlendirme',
                        '${student.evaluationTime!.day.toString().padLeft(2, '0')}.'
                            '${student.evaluationTime!.month.toString().padLeft(2, '0')}.'
                            '${student.evaluationTime!.year} '
                            '${student.evaluationTime!.hour.toString().padLeft(2, '0')}:'
                            '${student.evaluationTime!.minute.toString().padLeft(2, '0')}',
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Puan Detayı
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kriter Puanları',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0f3460),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...Evaluation.criteria.entries.map((entry) {
                      final score = eval?.scores[entry.key] ?? 0;
                      final ratio = score / entry.value;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(entry.key, style: const TextStyle(fontSize: 13)),
                                Text(
                                  '${score.toStringAsFixed(0)} / ${entry.value}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 6,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  ratio >= 0.8
                                      ? const Color(0xFF2d6a4f)
                                      : ratio >= 0.5
                                          ? const Color(0xFFffc300)
                                          : const Color(0xFFe76f51),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

            if (eval?.notes != null && eval!.notes!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Notlar',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0f3460),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(eval.notes!),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Aksiyon Butonları
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final bytes = await context
                          .read<AppProvider>()
                          .generateStudentReportPdf(student);
                      if (context.mounted) {
                        await Printing.layoutPdf(
                          onLayout: (_) async => Uint8List.fromList(bytes),
                          name: '${student.fullName}_karne.pdf',
                        );
                      }
                    },
                    icon: const Icon(Icons.print),
                    label: const Text('Yazdır / PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0f3460),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Geri Dön'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0f3460),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Değerlendirmeyi Sıfırla
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _confirmReset(context, student),
                icon: const Icon(Icons.restore, size: 18),
                label: const Text('Değerlendirmeyi Sıfırla'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFc1121f),
                  side: const BorderSide(color: Color(0xFFc1121f)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0f3460),
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context, Student student) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Değerlendirmeyi Sıfırla'),
        content: Text(
          '${student.fullName} için tüm puanlamayı silip "Bekliyor" moduna döndürmek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx); // dialog'u kapat
              context.read<AppProvider>().clearEvaluation(student.studentNo);
              // Bir önceki sayfaya dön (karne → liste/selection)
              if (context.mounted) Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFc1121f)),
            child: const Text('Evet, Sıfırla'),
          ),
        ],
      ),
    );
  }
}
