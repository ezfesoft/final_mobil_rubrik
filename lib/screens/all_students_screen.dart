import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/student.dart';
import '../providers/app_provider.dart';
import 'report_card_screen.dart';
import 'evaluation_screen.dart';

class AllStudentsScreen extends StatelessWidget {
  final bool selectMode;

  const AllStudentsScreen({super.key, this.selectMode = false});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final students = provider.students;

        return Scaffold(
          appBar: AppBar(
            title: Text(selectMode ? 'Öğrenci Seçin' : 'Tüm Öğrenciler'),
            backgroundColor: const Color(0xFF0f3460),
            foregroundColor: Colors.white,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(60),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: const Color(0xFF16213e),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _filterChip(
                        'Tümü', provider.totalStudents, const Color(0xFF0f3460)),
                    _filterChip(
                        'Değerlendirilen', provider.evaluatedCount, Colors.green),
                    _filterChip('Kalan',
                        provider.unevaluatedStudents.length, Colors.orange),
                    _filterChip(
                      'Geçen',
                      provider.evaluatedStudents
                          .where((s) => s.evaluation!.passed)
                          .length,
                      const Color(0xFF2d6a4f),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: students.length,
            itemBuilder: (context, index) {
              final student = students[index];
              return _StudentListTile(
                student: student,
                isSelectMode: selectMode,
                onTap: () {
                  if (selectMode) {
                    Navigator.pop(context, student);
                  } else if (student.evaluated) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReportCardScreen(student: student),
                      ),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EvaluationScreen(student: student),
                      ),
                    );
                  }
                },
                onLongPress: student.evaluated && !selectMode
                    ? () => _confirmResetFromList(context, student)
                    : null,
              );
            },
          ),
        );
      },
    );
  }

  void _confirmResetFromList(BuildContext context, Student student) {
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
              Navigator.pop(ctx);
              context.read<AppProvider>().clearEvaluation(student.studentNo);
            },
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFc1121f)),
            child: const Text('Evet, Sıfırla'),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, int count, Color color) {
    return Chip(
      avatar: CircleAvatar(
        backgroundColor: color.withAlpha(40),
        radius: 10,
        child: Text(
          count.toString(),
          style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold),
        ),
      ),
      label: Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
      backgroundColor: Colors.white.withAlpha(15),
    );
  }
}

class _StudentListTile extends StatelessWidget {
  final Student student;
  final bool isSelectMode;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _StudentListTile({
    required this.student,
    required this.isSelectMode,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final eval = student.evaluation;
    final totalScore = eval?.totalScore ?? 0;
    final passed = eval?.passed ?? false;

    Color statusColor;
    String statusText;

    if (!student.evaluated) {
      statusColor = Colors.orange;
      statusText = 'Bekliyor';
    } else if (passed) {
      statusColor = const Color(0xFF2d6a4f);
      statusText = 'Geçti (${totalScore.toStringAsFixed(0)})';
    } else {
      statusColor = const Color(0xFFc1121f);
      statusText = 'Kaldı (${totalScore.toStringAsFixed(0)})';
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        onLongPress: onLongPress,
        leading: CircleAvatar(
          backgroundColor: statusColor.withAlpha(30),
          child: Text(
            student.ad[0],
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: statusColor,
            ),
          ),
        ),
        title: Text(
          student.fullName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${student.studentNo}  •  Sıra: ${student.siraNo}'
          '  •  Vize: ${student.vizeNotu >= 0 ? student.vizeNotu.toStringAsFixed(0) : "-"}'
          '${student.githubLink != null && student.githubLink!.isNotEmpty ? '  •  🔗' : ''}'
          '${!student.katilim && student.evaluated ? '  •  Katılmadı' : ''}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withAlpha(25),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                statusText,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: statusColor),
              ),
              if (student.evaluated)
                Text(
                  'Ders: ${student.dersNotu.toStringAsFixed(1)} (${student.harfNotu})',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: student.dersNotu >= 50 ? const Color(0xFF2d6a4f) : const Color(0xFFc1121f),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
