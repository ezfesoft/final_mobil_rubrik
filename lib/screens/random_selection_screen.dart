import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/student.dart';
import 'evaluation_screen.dart';

class RandomSelectionScreen extends StatelessWidget {
  const RandomSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Rastgele Öğrenci Seçimi'),
            backgroundColor: const Color(0xFFe94560),
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Kalan öğrenci sayısı
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0f3460).withAlpha(20),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Kalan: ${provider.unevaluatedStudents.length} / ${provider.totalStudents}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0f3460),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Seçili öğrenci
                  if (provider.currentStudent != null) ...[
                    const Text(
                      '🎤 Şimdi Sunum Yapacak',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    _StudentHighlightCard(
                      student: provider.currentStudent!,
                      isCurrent: true,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EvaluationScreen(
                              student: provider.currentStudent!,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 30),
                  ],

                  // Sıradaki öğrenci
                  if (provider.nextStudent != null) ...[
                    const Text(
                      '⏳ Sırada Hazır Bekleyen',
                      style: TextStyle(fontSize: 14, color: Colors.orange),
                    ),
                    const SizedBox(height: 8),
                    _StudentHighlightCard(
                      student: provider.nextStudent!,
                      isCurrent: false,
                      onTap: null,
                    ),
                    const SizedBox(height: 30),
                  ],

                  // Seç butonu
                  if (provider.currentStudent == null) ...[
                    const Icon(
                      Icons.touch_app_rounded,
                      size: 80,
                      color: Color(0xFFe94560),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Rastgele öğrenci seçmek için',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    const Text(
                      'butona dokunun',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                  ],

                  SizedBox(
                    width: 220,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: provider.unevaluatedStudents.isEmpty
                          ? null
                          : () => provider.pickRandomStudent(),
                      icon: const Icon(Icons.shuffle, size: 28),
                      label: Text(
                        provider.currentStudent != null
                            ? 'Sonraki Öğrenci'
                            : 'Rastgele Seç',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFe94560),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Puanlamaya geç
                  if (provider.currentStudent != null)
                    SizedBox(
                      width: 220,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EvaluationScreen(
                                student: provider.currentStudent!,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.grading),
                        label: const Text(
                          'Puanlamaya Geç',
                          style: TextStyle(fontSize: 16),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0f3460),
                          side: const BorderSide(color: Color(0xFF0f3460)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),

                  if (provider.unevaluatedStudents.isEmpty &&
                      provider.currentStudent == null)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        '🎉 Tüm öğrenciler değerlendirildi!',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2d6a4f),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StudentHighlightCard extends StatelessWidget {
  final Student student;
  final bool isCurrent;
  final VoidCallback? onTap;

  const _StudentHighlightCard({
    required this.student,
    required this.isCurrent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: isCurrent ? 8 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isCurrent ? const Color(0xFFe94560) : Colors.orange,
          width: isCurrent ? 2.5 : 1.5,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 260,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar
              CircleAvatar(
                radius: 40,
                backgroundColor: (isCurrent
                        ? const Color(0xFFe94560)
                        : Colors.orange)
                    .withAlpha(30),
                child: Text(
                  student.ad[0],
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: isCurrent
                        ? const Color(0xFFe94560)
                        : Colors.orange,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                student.fullName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                student.studentNo,
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
              if (student.githubLink != null && student.githubLink!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '🔗 ${student.githubLink}',
                  style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
