import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../repositories/resource_repository.dart';
import '../models/resource_model.dart';
import '../providers/resource_provider.dart';

class PastPapersScreen extends ConsumerStatefulWidget {
  const PastPapersScreen({super.key});

  @override
  ConsumerState<PastPapersScreen> createState() => _PastPapersScreenState();
}

class _PastPapersScreenState extends ConsumerState<PastPapersScreen> {
  final List<int> _years = List.generate(15, (index) => 2010 + index); // 2010 to 2024

  void _showYearPapers(int year) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          expand: false,
          builder: (context, scrollController) {
            return Consumer(
              builder: (context, ref, child) {
                // Query past papers matching selected year
                final repository = ref.watch(resourceRepositoryProvider);
                final papersFuture = repository.getResources(year: year.toString(), type: 'PAST_PAPER');

                return FutureBuilder<List<ResourceModel>>(
                  future: papersFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final papers = snapshot.data ?? [];
                    if (papers.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.sentiment_dissatisfied_outlined, size: 64, color: Colors.grey),
                            const SizedBox(height: 16),
                            Text(
                              'No Past Papers Recorded For $year',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ],
                        ),
                      );
                    }

                    // Organize into IOE vs KU
                    final ioePapers = papers.where((p) => p.examType == 'IOE').toList();
                    final kuPapers = papers.where((p) => p.examType == 'KU').toList();

                    return SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Entrance Exam Papers: $year',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
                              ),
                              const Spacer(),
                              ElevatedButton.icon(
                                onPressed: () => _downloadAllForYear(papers),
                                icon: const Icon(Icons.download_for_offline, size: 16),
                                label: const Text('Download All', style: TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          
                          if (ioePapers.isNotEmpty) ...[
                            _buildExamPaperSection('IOE Entrance Papers', ioePapers, AppConstants.primaryColor),
                            const SizedBox(height: 20),
                          ],
                          
                          if (kuPapers.isNotEmpty) ...[
                            _buildExamPaperSection('KU Entrance Papers', kuPapers, AppConstants.navyColor),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildExamPaperSection(String title, List<ResourceModel> papers, Color brandColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: brandColor),
        ),
        const SizedBox(height: 8),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: papers.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final paper = papers[index];
            final isCached = ref.watch(cacheProvider.notifier).isCached(paper.id);

            return Card(
              elevation: 0.5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: Colors.grey[200]!),
              ),
              child: ListTile(
                title: Text(paper.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                trailing: isCached
                    ? const Icon(Icons.offline_pin, color: Colors.green)
                    : Icon(Icons.arrow_forward_ios_rounded, size: 14, color: brandColor),
                onTap: () {
                  Navigator.pop(context); // dismiss bottomsheet
                  context.push('/resources/${paper.id}', extra: paper);
                },
              ),
            );
          },
        ),
      ],
    );
  }

  void _downloadAllForYear(List<ResourceModel> papers) async {
    Navigator.pop(context); // dismiss bottomsheet
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Downloading all question papers and answer keys...', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ),
    );

    // Download each resource sequentially
    for (final paper in papers) {
      final notifier = ref.read(downloadProvider(paper.id).notifier);
      await notifier.downloadResource(paper);
    }

    if (mounted) {
      Navigator.pop(context); // close dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully downloaded all past papers for this year!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Past Question Papers'),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.1,
        ),
        itemCount: _years.length,
        itemBuilder: (context, index) {
          final year = _years[index];
          return Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _showYearPapers(year),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      year.toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppConstants.navyColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'IOE + KU',
                      style: TextStyle(color: Colors.grey[500], fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
