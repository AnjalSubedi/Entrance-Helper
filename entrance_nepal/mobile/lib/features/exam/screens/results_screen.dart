import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../repositories/exam_repository.dart';

final examResultsProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, sessionId) async {
  final repository = ExamRepository();
  return repository.getSessionResults(sessionId);
});

class ResultsScreen extends ConsumerStatefulWidget {
  final String sessionId;

  const ResultsScreen({
    super.key,
    required this.sessionId,
  });

  @override
  ConsumerState<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends ConsumerState<ResultsScreen> {
  String _questionFilter = 'ALL'; // ALL | CORRECT | WRONG | SKIPPED

  @override
  Widget build(BuildContext context) {
    final resultsAsync = ref.watch(examResultsProvider(widget.sessionId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exam Score Report'),
        leading: IconButton(
          icon: const Icon(Icons.home_outlined),
          onPressed: () => context.go('/tests'),
        ),
      ),
      body: resultsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: AppConstants.primaryColor),
              const SizedBox(height: 12),
              const Text('Failed to load score report.'),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.refresh(examResultsProvider(widget.sessionId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (results) {
          final double score = (results['score'] as num).toDouble();
          final examType = results['examType'] as String;
          final testTitle = results['testTitle'] as String;
          final double percentile = (results['percentileRank'] as num).toDouble();
          final subjectBreakdown = results['subjectBreakdown'] as Map<String, dynamic>;
          final questionsList = results['questions'] as List<dynamic>;

          final brandColor = examType == 'IOE' ? AppConstants.primaryColor : AppConstants.navyColor;

          // Aggregates
          int totalCorrect = 0;
          int totalWrong = 0;
          int totalSkipped = 0;

          subjectBreakdown.forEach((key, value) {
            totalCorrect += value['correct'] as int? ?? 0;
            totalWrong += value['wrong'] as int? ?? 0;
            totalSkipped += value['skipped'] as int? ?? 0;
          });

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // SECTION 1 — Score Hero
                _buildScoreHero(score, examType, percentile, totalCorrect, totalWrong, totalSkipped, brandColor),
                const SizedBox(height: 30),

                // SECTION 2 — Recommendations "📌 Your Focus Areas"
                _buildRecommendations(subjectBreakdown, totalSkipped, totalWrong, examType),
                const SizedBox(height: 30),

                // SECTION 3 — Subject Breakdown
                const Text(
                  'Subject Performance Breakdown',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
                ),
                const SizedBox(height: 12),
                ...subjectBreakdown.keys.map((sub) {
                  final data = subjectBreakdown[sub];
                  return _buildSubjectProgressCard(
                    subject: sub,
                    correct: data['correct'] as int,
                    wrong: data['wrong'] as int,
                    skipped: data['skipped'] as int,
                    accuracy: (data['accuracy'] as num).toDouble(),
                    isIOE: examType == 'IOE',
                  );
                }),
                const SizedBox(height: 30),

                // SECTION 4 — Question Review
                Row(
                  children: [
                    const Text(
                      'Question Review',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
                    ),
                    const Spacer(),
                    // Filter Chips
                    DropdownButton<String>(
                      value: _questionFilter,
                      underline: const SizedBox(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _questionFilter = val;
                          });
                        }
                      },
                      items: const [
                        DropdownMenuItem(value: 'ALL', child: Text('All Qs')),
                        DropdownMenuItem(value: 'CORRECT', child: Text('✓ Correct')),
                        DropdownMenuItem(value: 'WRONG', child: Text('✗ Wrong')),
                        DropdownMenuItem(value: 'SKIPPED', child: Text('— Skipped')),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildQuestionReviewList(questionsList),
                const SizedBox(height: 40),

                // Actions Bottom
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.go('/tests'),
                        child: const Text('Try Another Test'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => context.push('/analytics'),
                        style: ElevatedButton.styleFrom(backgroundColor: brandColor),
                        child: const Text('My Analytics'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  // Circular Score progress ring
  Widget _buildScoreHero(
    double score,
    String examType,
    double percentile,
    int correct,
    int wrong,
    int skipped,
    Color brandColor,
  ) {
    String gradeBadge = '📚 Keep Studying (<60)';
    if (score >= 80) gradeBadge = '🏆 Excellent (>80)';
    else if (score >= 60) gradeBadge = '👍 Good (60-80)';

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const Text(
              'Final Grade Evaluation',
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 16),
            // Custom Painter Progress Ring
            SizedBox(
              height: 140,
              width: 140,
              child: CustomPaint(
                painter: ScoreRingPainter(
                  score: score,
                  maxScore: 100.0,
                  ringColor: brandColor,
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        score.toStringAsFixed(2).replaceAll('.00', ''),
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: brandColor,
                        ),
                      ),
                      const Text(
                        '/ 100 Marks',
                        style: TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: brandColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                gradeBadge,
                style: TextStyle(color: brandColor, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
            const SizedBox(height: 24),
            Divider(color: Colors.grey[200]),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildScoreStat('Correct', '$correct', Colors.green),
                _buildScoreStat('Wrong', '$wrong', AppConstants.primaryColor),
                _buildScoreStat('Skipped', '$skipped', Colors.grey[600]!),
                _buildScoreStat('Percentile', '${percentile.toStringAsFixed(1)}%', Colors.blue[800]!),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildScoreStat(String label, String val, Color color) {
    return Column(
      children: [
        Text(val, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  // Recommendations Module
  Widget _buildRecommendations(Map<String, dynamic> subjectBreakdown, int skipped, int wrong, String examType) {
    List<String> recommendationList = [];

    subjectBreakdown.forEach((sub, data) {
      final acc = (data['accuracy'] as num).toDouble();
      if (acc < 50.0) {
        recommendationList.add('⚠️ Weak: $sub — Revise weak core topics and syllabus chapters immediately.');
      } else if (acc < 70.0) {
        recommendationList.add('📈 Improving: $sub — Practice mid-level mock sets to boost chapter confidence.');
      } else {
        recommendationList.add('✅ Strong: $sub — Maintain weekly revisions to secure full marks.');
      }
    });

    if (skipped > 15) {
      recommendationList.add('⏱️ Speed Issue: You left $skipped questions unanswered. Try aiming for 1.2 mins/question.');
    }

    if (examType == 'IOE' && wrong > 20) {
      final double marksLost = wrong * 0.25;
      recommendationList.add('⚠️ IOE Tip: $wrong wrong answers cost you -$marksLost marks in negative penalties. Guess only when >60% confident.');
    }

    recommendationList.add('📅 Daily plan guidelines: Physics 2hr | Maths 1.5hr | Chemistry 1hr | English 30min');

    return Card(
      elevation: 0,
      color: Colors.blue[50],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.blue[200]!, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: Colors.blue[800], size: 24),
                const SizedBox(width: 8),
                Text(
                  '📌 Your Focus Areas',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue[800]),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...recommendationList.map((rec) => Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(color: Colors.blue[800], fontSize: 16, fontWeight: FontWeight.bold)),
                      Expanded(
                        child: Text(
                          rec,
                          style: TextStyle(fontSize: 13, color: Colors.blue[900], height: 1.4),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectProgressCard({
    required String subject,
    required int correct,
    required int wrong,
    required int skipped,
    required double accuracy,
    required bool isIOE,
  }) {
    final total = correct + wrong + skipped;
    final double marksLost = wrong * 0.25;

    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(subject, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text(
                  'Accuracy: ${accuracy.toStringAsFixed(1)}%',
                  style: TextStyle(color: accuracy >= 70 ? Colors.green : Colors.amber[800], fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Custom linear progress indicators
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    if (correct > 0)
                      Expanded(flex: correct, child: Container(color: Colors.green)),
                    if (wrong > 0)
                      Expanded(flex: wrong, child: Container(color: AppConstants.primaryColor)),
                    if (skipped > 0)
                      Expanded(flex: skipped, child: Container(color: Colors.grey[300])),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$correct Correct  |  $wrong Wrong  |  $skipped Skipped',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                if (isIOE && wrong > 0)
                  Text(
                    '-${marksLost.toStringAsFixed(2).replaceAll('.00', '')} Penalties',
                    style: const TextStyle(color: AppConstants.primaryColor, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionReviewList(List<dynamic> questions) {
    List<dynamic> filtered = [];
    for (final q in questions) {
      final isCorrect = q['isCorrect'] as bool;
      final selected = q['selectedAnswer'];

      bool include = false;
      if (_questionFilter == 'ALL') {
        include = true;
      } else if (_questionFilter == 'CORRECT' && isCorrect) {
        include = true;
      } else if (_questionFilter == 'WRONG' && selected != null && !isCorrect) {
        include = true;
      } else if (_questionFilter == 'SKIPPED' && selected == null) {
        include = true;
      }

      if (include) {
        filtered.add(q);
      }
    }

    if (filtered.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Center(
            child: Text('No questions match the active filter criteria.', style: TextStyle(color: Colors.grey)),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final q = filtered[index];
        final isCorrect = q['isCorrect'] as bool;
        final selected = q['selectedAnswer'] as int?;
        final correctIdx = q['correctAnswer'] as int;

        String answerStatus = '— Skipped';
        Color statusColor = Colors.grey;
        IconData statusIcon = Icons.remove;

        if (selected != null) {
          if (isCorrect) {
            answerStatus = '✓ Correct';
            statusColor = Colors.green;
            statusIcon = Icons.check_circle_outline;
          } else {
            answerStatus = '✗ Wrong';
            statusColor = AppConstants.primaryColor;
            statusIcon = Icons.cancel_outlined;
          }
        }

        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 10),
          child: ExpansionTile(
            leading: Icon(statusIcon, color: statusColor),
            title: Text(
              q['questionText'] as String,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${q['subject']} • ${q['chapter']} • $answerStatus',
              style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      q['questionText'] as String,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    _buildOptionReviewRow('A. ', q['optionA'] as String, selected == 0, correctIdx == 0),
                    const SizedBox(height: 6),
                    _buildOptionReviewRow('B. ', q['optionB'] as String, selected == 1, correctIdx == 1),
                    const SizedBox(height: 6),
                    _buildOptionReviewRow('C. ', q['optionC'] as String, selected == 2, correctIdx == 2),
                    const SizedBox(height: 6),
                    _buildOptionReviewRow('D. ', q['optionD'] as String, selected == 3, correctIdx == 3),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Mentor Explanation:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            q['explanation'] as String? ?? 'No explanation available.',
                            style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.black87),
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildOptionReviewRow(String label, String text, bool isSelected, bool isCorrect) {
    Color color = Colors.transparent;
    Border border = Border.all(color: Colors.grey[200]!);
    Color labelColor = Colors.black54;

    if (isCorrect) {
      color = Colors.green[50]!;
      border = Border.all(color: Colors.green[300]!, width: 1.5);
      labelColor = Colors.green[800]!;
    } else if (isSelected) {
      color = Colors.red[50]!;
      border = Border.all(color: Colors.red[200]!, width: 1.5);
      labelColor = AppConstants.primaryColor;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        border: border,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: labelColor)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
          if (isCorrect)
            const Icon(Icons.check, color: Colors.green, size: 16)
          else if (isSelected)
            const Icon(Icons.close, color: AppConstants.primaryColor, size: 16),
        ],
      ),
    );
  }
}

// Circular Score Ring Painter
class ScoreRingPainter extends CustomPainter {
  final double score;
  final double maxScore;
  final Color ringColor;

  ScoreRingPainter({
    required this.score,
    required this.maxScore,
    required this.ringColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.width / 2;
    final double strokeWidth = 10.0;

    // Track Background Ring
    final Paint bgPaint = Paint()
      ..color = Colors.grey[200]!
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(Offset(radius, radius), radius - strokeWidth / 2, bgPaint);

    // Active Score arc ring
    final Paint scorePaint = Paint()
      ..color = ringColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final double sweepAngle = (score / maxScore) * 2 * pi;

    canvas.drawArc(
      Rect.fromCircle(center: Offset(radius, radius), radius: radius - strokeWidth / 2),
      -pi / 2,
      sweepAngle,
      false,
      scorePaint,
    );
  }

  @override
  bool shouldRepaint(covariant ScoreRingPainter oldDelegate) {
    return oldDelegate.score != score || oldDelegate.ringColor != ringColor;
  }
}
