import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/constants/app_constants.dart';
import '../../exam/repositories/exam_repository.dart';

final analyticsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repository = ExamRepository();
  // Call backend analytics endpoint
  final response = await repository.getHistory(page: 1, limit: 1); // mock query or separate network call
  
  // Directly hit backend /analytics/me endpoint via custom dio call
  final dio = Dio();
  final secureStorage = const FlutterSecureStorage();
  final token = await secureStorage.read(key: AppConstants.secureAccessTokenKey);
  
  final res = await dio.get('http://10.0.2.2:5000/analytics/me', options: Options(
    headers: {
      'Authorization': 'Bearer $token',
    }
  ));
  return res.data;
});

// Import secure storage for custom provider call
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dio/dio.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(analyticsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Performance Analytics'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(analyticsProvider.future),
        child: analyticsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.show_chart, size: 64, color: Colors.grey),
                const SizedBox(height: 12),
                const Text('Start practicing mock exams to build analytics!'),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () => ref.refresh(analyticsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (data) {
            final int totalTests = data['totalTests'] as int? ?? 0;
            final double avgScore = (data['averageScore'] as num? ?? 0).toDouble();
            final double avgTime = (data['avgTimePerQuestion'] as num? ?? 0).toDouble();
            final double platformAvg = (data['platformAvgTimePerQuestion'] as num? ?? 50.0).toDouble();
            final double percentile = (data['percentileRank'] as num? ?? 0).toDouble();

            final scoreHistory = data['scoreHistory'] as List<dynamic>? ?? [];
            final subjectAccuracy = data['subjectAccuracy'] as Map<String, dynamic>? ?? {};
            final weakTopics = data['weakTopics'] as List<dynamic>? ?? [];

            if (totalTests == 0) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.analytics_outlined, size: 72, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      const Text(
                        'No Data Recorded Yet',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppConstants.navyColor),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Complete your first mock test to unlock deep performance breakdowns and AI recommendations.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[600], fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                ),
              );
            }

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // KPI cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildKpiCard('Total Tests', '$totalTests', Colors.blue[800]!),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildKpiCard('Average Score', '$avgScore%', AppConstants.primaryColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Trend chart scoreHistory
                  const Text(
                    'Practice Score Trends',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
                  ),
                  const SizedBox(height: 12),
                  _buildScoreTrendChart(scoreHistory),
                  const SizedBox(height: 30),

                  // Subject accuracy BarChart
                  const Text(
                    'Subject Accuracies',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
                  ),
                  const SizedBox(height: 12),
                  _buildSubjectAccuracyChart(subjectAccuracy),
                  const SizedBox(height: 30),

                  // Speed analysis card
                  _buildSpeedCard(avgTime, platformAvg),
                  const SizedBox(height: 30),

                  // Weak Topics List
                  const Text(
                    '📌 Chapters Needing Attention',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
                  ),
                  const SizedBox(height: 12),
                  if (weakTopics.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Center(
                          child: Text(
                            'Excellent! All your subject chapters currently maintain an accuracy rate above 60%.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey[600], fontSize: 13),
                          ),
                        ),
                      ),
                    )
                  else
                    ...weakTopics.map((topic) {
                      return _buildWeakTopicRow(
                        topic['subject'] as String,
                        topic['chapter'] as String,
                        topic['wrongCount'] as int,
                      );
                    }),
                  const SizedBox(height: 30),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildKpiCard(String label, String value, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // score trends fl_chart line chart
  Widget _buildScoreTrendChart(List<dynamic> history) {
    List<FlSpot> spots = [];
    for (int i = 0; i < history.length; i++) {
      final score = (history[i]['score'] as num).toDouble();
      spots.add(FlSpot(i.toDouble(), score));
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: SizedBox(
          height: 180,
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey[200]!)),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: AppConstants.primaryColor,
                  barWidth: 4,
                  belowBarData: BarAreaData(
                    show: true,
                    color: AppConstants.primaryColor.withOpacity(0.1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // fl_chart bar chart
  Widget _buildSubjectAccuracyChart(Map<String, dynamic> subjectAccuracy) {
    final List<String> subjects = ['Physics', 'Chemistry', 'Maths', 'English'];
    final List<Color> colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple];

    List<BarChartGroupData> groups = [];
    for (int i = 0; i < subjects.length; i++) {
      final sub = subjects[i];
      final acc = (subjectAccuracy[sub]?['accuracy'] as num? ?? 0.0).toDouble();

      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: acc,
              color: colors[i],
              width: 18,
              borderRadius: BorderRadius.circular(4),
            )
          ],
        ),
      );
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx >= 0 && idx < subjects.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            subjects[idx].substring(0, 4),
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
              ),
              barGroups: groups,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpeedCard(double userTime, double platformTime) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.speed, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'Attempt Speed Analysis',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue[900]),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSpeedStat('Your Average', '${userTime}s', Colors.green),
                _buildSpeedStat('Platform Avg', '${platformTime}s', Colors.grey),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildWeakTopicRow(String subject, String chapter, int wrong) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                subject,
                style: const TextStyle(color: AppConstants.primaryColor, fontWeight: FontWeight.bold, fontSize: 11),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(chapter, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text('$wrong questions failed recently', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.warning_amber_rounded, color: Colors.red[300]),
          ],
        ),
      ),
    );
  }
}
