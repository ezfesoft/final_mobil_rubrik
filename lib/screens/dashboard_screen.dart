import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import '../providers/app_provider.dart';
import 'random_selection_screen.dart';
import 'all_students_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Değerlendirme Paneli'),
            backgroundColor: const Color(0xFF0f3460),
            foregroundColor: Colors.white,
            elevation: 2,
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Çıkış',
                onPressed: () {
                  Navigator.pushReplacementNamed(context, '/login');
                },
              ),
            ],
          ),
          body: provider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // İstatistik Kartları
                      Row(
                        children: [
                          _StatCard(
                            title: 'Toplam',
                            value: provider.totalStudents.toString(),
                            icon: Icons.people,
                            color: const Color(0xFF0f3460),
                          ),
                          const SizedBox(width: 12),
                          _StatCard(
                            title: 'Değerlendirilen',
                            value: provider.evaluatedCount.toString(),
                            icon: Icons.check_circle,
                            color: const Color(0xFF2d6a4f),
                          ),
                          const SizedBox(width: 12),
                          _StatCard(
                            title: 'Ortalama',
                            value: provider.classAverage.toStringAsFixed(1),
                            icon: Icons.bar_chart,
                            color: const Color(0xFFe94560),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // Ana Aksiyon Butonları
                      _MenuButton(
                        icon: Icons.shuffle_rounded,
                        title: 'Rastgele Öğrenci Seç',
                        subtitle: 'Sunum sırasını belirle, puanlamaya geç',
                        color: const Color(0xFFe94560),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RandomSelectionScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _MenuButton(
                        icon: Icons.list_alt_rounded,
                        title: 'Tüm Öğrenciler',
                        subtitle: 'Liste görünümü, puan düzenleme, karne',
                        color: const Color(0xFF0f3460),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AllStudentsScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _MenuButton(
                        icon: Icons.upload_file_rounded,
                        title: 'CSV İçe/Dışa Aktar',
                        subtitle: 'GitHub linklerini CSV ile içe aktar, puanları dışa aktar',
                        color: const Color(0xFF16213e),
                        onTap: () => _showCsvDialog(context, provider),
                      ),
                      const SizedBox(height: 14),
                      _MenuButton(
                        icon: Icons.picture_as_pdf_rounded,
                        title: 'PDF Çıktısı Al',
                        subtitle: 'Tek öğrenci karnesi veya tüm öğrenciler toplu PDF',
                        color: const Color(0xFF2d6a4f),
                        onTap: () => _showPdfDialog(context, provider),
                      ),

                      const Spacer(),
                      Text(
                        'Geçme Notu: 50 | Değerlendirilmeyen: ${provider.unevaluatedStudents.length}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  void _showCsvDialog(BuildContext context, AppProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('CSV İşlemleri'),
        content: const Text(
          'CSV formatı: öğrenci_no,ad_soyad,github_link\n\n'
          '• GitHub linklerini CSV\'den içe aktarabilir\n'
          '• Tüm puanları CSV olarak dışa aktarabilirsiniz.',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final count = await provider.importGithubLinksFromCsv();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$count öğrencinin GitHub linki güncellendi.')),
                );
              }
            },
            child: const Text('GitHub Linklerini İçe Aktar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final csv = await provider.exportAllScoresToCsv();
              if (context.mounted) {
                _showCsvPreview(context, csv);
              }
            },
            child: const Text('Puanları Dışa Aktar'),
          ),
        ],
      ),
    );
  }

  void _showCsvPreview(BuildContext context, String csv) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('CSV Çıktısı'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: SingleChildScrollView(
            child: SelectableText(
              csv,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  void _showPdfDialog(BuildContext context, AppProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PDF Çıktısı'),
        content: const Text(
          '• Tek öğrenci: Seçtiğiniz öğrencinin A4 karnesi\n'
          '• Tümü: Değerlendirilen tüm öğrencilerin karneleri tek PDF\'te',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              // Öğrenci seçimi için listeye git
              if (context.mounted) {
                final student = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AllStudentsScreen(selectMode: true),
                  ),
                );
                if (student != null && context.mounted) {
                  final bytes =
                      await provider.generateStudentReportPdf(student);
                  if (context.mounted) {
                    _showPdfPreview(context, bytes);
                  }
                }
              }
            },
            child: const Text('Tek Öğrenci'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final bytes = await provider.generateAllReportsPdf();
              if (context.mounted) {
                _showPdfPreview(context, bytes);
              }
            },
            child: const Text('Tüm Öğrenciler'),
          ),
        ],
      ),
    );
  }

  void _showPdfPreview(BuildContext context, List<int> bytes) {
    // Doğrudan yazdırma dialog'unu aç
    Printing.layoutPdf(
      onLayout: (_) async => Uint8List.fromList(bytes),
      name: 'degerlendirme_karnesi.pdf',
    );
  }
}

// ─── Yardımcı Widget'lar ───

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withAlpha(60)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _MenuButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

