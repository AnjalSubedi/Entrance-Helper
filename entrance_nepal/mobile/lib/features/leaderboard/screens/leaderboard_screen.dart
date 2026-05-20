import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/constants/app_constants.dart';

// Leaderboard state parameters to support filter switches
class LeaderboardParams {
  final String examType; // IOE | KU | ALL
  final String period; // weekly | alltime

  LeaderboardParams({required this.examType, required this.period});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeaderboardParams &&
          runtimeType == other.runtimeType &&
          examType == other.examType &&
          period == other.period;

  @override
  int get hashCode => examType.hashCode ^ period.hashCode;
}

final leaderboardProvider = FutureProvider.family<Map<String, dynamic>, LeaderboardParams>((ref, params) async {
  final dio = Dio();
  final secureStorage = const FlutterSecureStorage();
  final token = await secureStorage.read(key: AppConstants.secureAccessTokenKey);

  final res = await dio.get('http://10.0.2.2:5000/leaderboard', 
    queryParameters: {
      'type': params.examType,
      'period': params.period,
    },
    options: Options(
      headers: {
        'Authorization': 'Bearer $token',
      }
    ),
  );
  return res.data;
});

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _period = 'alltime'; // alltime | weekly

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // trigger rebuild to update parameters
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _getExamTypeFromIndex(int index) {
    switch (index) {
      case 0:
        return 'ALL';
      case 1:
        return 'IOE';
      case 2:
        return 'KU';
      default:
        return 'ALL';
    }
  }

  @override
  Widget build(BuildContext context) {
    final examType = _getExamTypeFromIndex(_tabController.index);
    final params = LeaderboardParams(examType: examType, period: _period);
    final leaderboardAsync = ref.watch(leaderboardProvider(params));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Entrance Leaderboard'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppConstants.primaryColor,
          labelColor: AppConstants.primaryColor,
          unselectedLabelColor: Colors.grey[600],
          tabs: const [
            Tab(text: 'Overall'),
            Tab(text: 'IOE'),
            Tab(text: 'KU'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Period selector toggle
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text('Period: ', style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('All Time', style: TextStyle(fontSize: 11)),
                  selected: _period == 'alltime',
                  selectedColor: AppConstants.navyColor.withOpacity(0.15),
                  onSelected: (val) {
                    if (val) setState(() => _period = 'alltime');
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Weekly', style: TextStyle(fontSize: 11)),
                  selected: _period == 'weekly',
                  selectedColor: AppConstants.navyColor.withOpacity(0.15),
                  onSelected: (val) {
                    if (val) setState(() => _period = 'weekly');
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Pinned User Card & List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(leaderboardProvider(params).future),
              child: leaderboardAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, stack) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.leaderboard_outlined, size: 64, color: Colors.grey),
                      const SizedBox(height: 12),
                      const Text('Failed to load leaderboard.'),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => ref.refresh(leaderboardProvider(params)),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (data) {
                  final currentUser = data['currentUserRank'] as Map<String, dynamic>?;
                  final list = data['leaderboard'] as List<dynamic>? ?? [];

                  return Column(
                    children: [
                      // Pinned Current User Card
                      if (currentUser != null && currentUser['rank'] > 0) ...[
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          padding: const EdgeInsets.all(16.0),
                          decoration: BoxDecoration(
                            color: AppConstants.primaryColor.withOpacity(0.06),
                            border: Border.all(color: AppConstants.primaryColor.withOpacity(0.3), width: 1.5),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: AppConstants.primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '#${currentUser['rank']}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${currentUser['name']} (You)',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${currentUser['testsCount']} Practice mock exams completed',
                                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${(currentUser['avgScore'] as num).toDouble()}%',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppConstants.primaryColor),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                      ],

                      // Leaderboard rows
                      Expanded(
                        child: list.isEmpty
                            ? ListView(
                                children: const [
                                  Padding(
                                    padding: EdgeInsets.all(64.0),
                                    child: Center(
                                      child: Text(
                                        'No practice attempts registered this period yet.',
                                        style: TextStyle(color: Colors.grey),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  )
                                ],
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16.0),
                                itemCount: list.length,
                                separatorBuilder: (context, index) => const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final r = list[index];
                                  final rank = r['rank'] as int;
                                  final name = r['name'] as String;
                                  final avgScore = (r['avgScore'] as num).toDouble();
                                  final testsCount = r['testsCount'] as int;
                                  final exType = r['examType'] as String;

                                  return _buildRankRow(rank, name, avgScore, testsCount, exType);
                                },
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankRow(int rank, String name, double avgScore, int testsCount, String examType) {
    Widget rankIndicator = Text(
      '#$rank',
      style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 14),
    );

    if (rank == 1) {
      rankIndicator = const Icon(Icons.emoji_events, color: Colors.amber, size: 24);
    } else if (rank == 2) {
      rankIndicator = const Icon(Icons.emoji_events, color: Colors.grey, size: 24);
    } else if (rank == 3) {
      rankIndicator = const Icon(Icons.emoji_events, color: Colors.brown, size: 24);
    }

    return Card(
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            SizedBox(width: 32, child: Center(child: rankIndicator)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blueGrey[50],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          examType,
                          style: TextStyle(color: Colors.blueGrey[800], fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$testsCount tests completed',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              '$avgScore%',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppConstants.navyColor),
            ),
          ],
        ),
      ),
    );
  }
}
