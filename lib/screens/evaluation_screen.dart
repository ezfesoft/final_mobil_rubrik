import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/student.dart';
import '../models/evaluation.dart';
import '../providers/app_provider.dart';
import 'report_card_screen.dart';

class EvaluationScreen extends StatefulWidget {
  final Student student;

  const EvaluationScreen({super.key, required this.student});

  @override
  State<EvaluationScreen> createState() => _EvaluationScreenState();
}

class _EvaluationScreenState extends State<EvaluationScreen> {
  late Map<String, double> _scores;
  bool _katilim = true;
  final _notesController = TextEditingController();
  final _githubController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scores = {for (var k in Evaluation.criteria.keys) k: 0};
    _githubController.text = widget.student.githubLink ?? '';
  }

  @override
  void dispose() {
    _notesController.dispose();
    _githubController.dispose();
    super.dispose();
  }

  double get _totalScore =>
      _scores.values.fold(0.0, (sum, v) => sum + v);

  double _computeDersNotu() {
    final vize = widget.student.vizeNotuEffective;
    return (vize * 0.4) + (_totalScore * 0.6);
  }

  String _computeHarfNotu() {
    final dn = _computeDersNotu();
    if (dn >= 90) return 'AA';
    if (dn >= 85) return 'BA';
    if (dn >= 80) return 'BB';
    if (dn >= 75) return 'CB';
    if (dn >= 70) return 'CC';
    if (dn >= 65) return 'DC';
    if (dn >= 60) return 'DD';
    if (dn >= 50) return 'FD';
    return 'FF';
  }

  Widget _notBox(String label, double value, double max, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value.toStringAsFixed(1),
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
        ),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.white54)),
      ],
    );
  }

  void _save() {
    final evaluation = Evaluation(
      scores: Map<String, double>.from(_scores),
      notes: _notesController.text.trim(),
    );

    context.read<AppProvider>().saveEvaluation(
          widget.student.studentNo,
          evaluation,
          _katilim,
        );

    // Sonucu göster
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ReportCardScreen(
          student: widget.student.copyWith(
            evaluation: evaluation,
            katilim: _katilim,
            evaluated: true,
            evaluationTime: DateTime.now(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.student.fullName),
        backgroundColor: const Color(0xFF0f3460),
        foregroundColor: Colors.white,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '#${widget.student.siraNo}',
                style: const TextStyle(fontSize: 14, color: Colors.white70),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Öğrenci özeti
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: const Color(0xFF0f3460),
                      child: Text(
                        widget.student.ad[0],
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.student.fullName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            widget.student.studentNo,
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // GitHub Link
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GitHub Repo Linki',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0f3460),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _githubController,
                      decoration: const InputDecoration(
                        hintText: 'GitHub linki...',
                        border: OutlineInputBorder(),
                        isDense: true,
                        prefixIcon: Icon(Icons.link),
                      ),
                      onChanged: (val) {
                        context
                            .read<AppProvider>()
                            .updateGithubLink(widget.student.studentNo, val);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Katılım
            Card(
              child: SwitchListTile(
                title: const Text(
                  'Öğrenci Sınava Katıldı',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  _katilim ? 'Katıldı ✓' : 'Katılmadı ✗',
                  style: TextStyle(
                    color: _katilim ? Colors.green : Colors.red,
                  ),
                ),
                value: _katilim,
                onChanged: (v) => setState(() => _katilim = v),
                secondary: Icon(
                  _katilim ? Icons.check_circle : Icons.cancel,
                  color: _katilim ? Colors.green : Colors.red,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Puanlama Kriterleri
            const Text(
              'Değerlendirme Kriterleri',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0f3460),
              ),
            ),
            const SizedBox(height: 12),

            ...Evaluation.criteria.entries.map((entry) {
              return _ScoreSlider(
                label: entry.key,
                maxScore: entry.value.toDouble(),
                value: _scores[entry.key] ?? 0,
                onChanged: (v) => setState(() => _scores[entry.key] = v),
              );
            }),

            // Notlar
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Notlar (Opsiyonel)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0f3460),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Öğrenci hakkında notlar...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Toplam ve Kaydet
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF0f3460),
                    const Color(0xFF16213e),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0f3460).withAlpha(80),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Vize + Final satırı
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _notBox(
                        'Vize (%40)',
                        widget.student.vizeNotuEffective,
                        100,
                        const Color(0xFFffc300),
                      ),
                      const Text('+', style: TextStyle(fontSize: 20, color: Colors.white54)),
                      _notBox(
                        'Final (%60)',
                        _totalScore,
                        100,
                        _totalScore >= 50 ? const Color(0xFF52b788) : const Color(0xFFe76f51),
                      ),
                      const Text('=', style: TextStyle(fontSize: 20, color: Colors.white54)),
                      _notBox(
                        'Ders Notu',
                        _computeDersNotu(),
                        100,
                        _computeDersNotu() >= 50 ? const Color(0xFF52b788) : const Color(0xFFe76f51),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Harf notu
                  Text(
                    _computeHarfNotu(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _computeDersNotu() >= 50 ? const Color(0xFF52b788) : const Color(0xFFe76f51),
                    ),
                  ),
                  const Divider(color: Colors.white24, height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'FİNAL PUANI',
                        style: TextStyle(fontSize: 14, color: Colors.white54),
                      ),
                      Text(
                        '${_totalScore.toStringAsFixed(0)} / 100',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: _totalScore >= 50
                              ? const Color(0xFF52b788)
                              : const Color(0xFFe76f51),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFe94560),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'PUANLAMAYI KAYDET',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _ScoreSlider extends StatelessWidget {
  final String label;
  final double maxScore;
  final double value;
  final ValueChanged<double> onChanged;

  const _ScoreSlider({
    required this.label,
    required this.maxScore,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final color = value >= maxScore * 0.8
        ? const Color(0xFF2d6a4f)
        : value >= maxScore * 0.5
            ? const Color(0xFFffc300)
            : const Color(0xFFe76f51);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withAlpha(25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${value.toStringAsFixed(0)} / ${maxScore.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderThemeData(
                activeTrackColor: color,
                thumbColor: color,
                inactiveTrackColor: color.withAlpha(40),
                overlayColor: color.withAlpha(40),
              ),
              child: Slider(
                value: value,
                min: 0,
                max: maxScore,
                divisions: maxScore.toInt(),
                label: value.toStringAsFixed(0),
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
