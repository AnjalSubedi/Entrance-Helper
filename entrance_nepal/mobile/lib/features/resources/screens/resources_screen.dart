import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/resource_provider.dart';
import '../models/resource_model.dart';

class ResourcesScreen extends ConsumerStatefulWidget {
  const ResourcesScreen({super.key});

  @override
  ConsumerState<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends ConsumerState<ResourcesScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isGridView = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showClearCacheDialog() {
    final cacheState = ref.read(cacheProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_sweep_outlined, color: AppConstants.primaryColor, size: 48),
        title: const Text('Clear Saved Downloads'),
        content: Text(
          'Your active resources cache holds currently ${cacheState.cacheSizeMb} MB of local files. '
          'Do you wish to delete all local PDFs from your device? You will need internet connection to view them again.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep Files'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(cacheProvider.notifier).clearAllCache();
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cache successfully cleared!'), backgroundColor: Colors.green),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
            child: const Text('Clear Cache'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(resourceFilterProvider);
    final resourcesAsync = ref.watch(resourcesProvider(1));
    final cacheState = ref.watch(cacheProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resource Library'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_edu),
            tooltip: 'Past Question Papers',
            onPressed: () => context.push('/past-papers'),
          ),
          IconButton(
            icon: const Icon(Icons.cleaning_services_outlined),
            tooltip: 'Clear Cache (${cacheState.cacheSizeMb} MB)',
            onPressed: _showClearCacheDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search books, notes, chapters...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(resourceFilterProvider.notifier).update(
                                (s) => s.copyWith(search: ''),
                              );
                        },
                      )
                    : null,
              ),
              onChanged: (val) {
                ref.read(resourceFilterProvider.notifier).update(
                      (s) => s.copyWith(search: val.trim()),
                    );
              },
            ),
          ),

          // 2. Dynamic horizontal filter lists
          _buildFilterChipsRow(),
          const Divider(height: 1),

          // 3. Grid vs List controls
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Text(
                  'Free Academic Notes',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[800], fontSize: 13),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
                  onPressed: () {
                    setState(() {
                      _isGridView = !_isGridView;
                    });
                  },
                ),
              ],
            ),
          ),

          // 4. Resources listings
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(resourcesProvider(1).future),
              child: resourcesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, stack) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.library_books, size: 64, color: Colors.grey),
                      const SizedBox(height: 12),
                      const Text('No learning resources matches the active filters.'),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => ref.refresh(resourcesProvider(1)),
                        child: const Text('Reset filters'),
                      ),
                    ],
                  ),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return ListView(
                      children: const [
                        Padding(
                          padding: EdgeInsets.all(64.0),
                          child: Center(
                            child: Text(
                              'No study guides or PDFs listed under these filters.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      ],
                    );
                  }

                  if (_isGridView) {
                    return GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.85,
                      ),
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        return _buildResourceGridCard(list[index]);
                      },
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: list.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      return _buildResourceListCard(list[index]);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChipsRow() {
    final filter = ref.watch(resourceFilterProvider);
    final notifier = ref.read(resourceFilterProvider.notifier);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          // ExamType
          _buildDropFilter<String>(
            label: filter.examType == 'ALL' ? 'Exam' : filter.examType,
            items: const ['ALL', 'IOE', 'KU'],
            onChanged: (val) {
              if (val != null) notifier.update((s) => s.copyWith(examType: val));
            },
          ),
          const SizedBox(width: 8),

          // Subjects
          _buildDropFilter<String>(
            label: filter.subject == 'ALL' ? 'Subject' : filter.subject,
            items: const ['ALL', 'Physics', 'Chemistry', 'Maths', 'English'],
            onChanged: (val) {
              if (val != null) notifier.update((s) => s.copyWith(subject: val));
            },
          ),
          const SizedBox(width: 8),

          // Resource type
          _buildDropFilter<String>(
            label: filter.type == 'ALL' ? 'Format' : filter.type,
            items: const ['ALL', 'PDF', 'NOTE', 'PAST_PAPER'],
            onChanged: (val) {
              if (val != null) notifier.update((s) => s.copyWith(type: val));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDropFilter<T>({
    required String label,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(20),
      ),
      child: DropdownButton<String>(
        value: items.contains(label) ? label : items[0],
        items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, style: const TextStyle(fontSize: 12)))).toList(),
        onChanged: onChanged,
        underline: const SizedBox(),
        icon: const Icon(Icons.arrow_drop_down, size: 16),
      ),
    );
  }

  Widget _buildResourceListCard(ResourceModel resource) {
    final isCached = ref.watch(cacheProvider.notifier).isCached(resource.id);
    final sizeStr = resource.fileSize != null 
        ? '${(resource.fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB' 
        : 'Free PDF';

    final brandColor = resource.examType == 'IOE' ? AppConstants.primaryColor : AppConstants.navyColor;

    return Card(
      elevation: 0.5,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: brandColor.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.picture_as_pdf, color: brandColor),
        ),
        title: Text(
          resource.title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: Row(
            children: [
              Text(
                '${resource.subject} • $sizeStr',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(width: 8),
              if (isCached)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Downloaded',
                    style: TextStyle(color: Colors.green, fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
        onTap: () => context.push('/resources/${resource.id}', extra: resource),
      ),
    );
  }

  Widget _buildResourceGridCard(ResourceModel resource) {
    final isCached = ref.watch(cacheProvider.notifier).isCached(resource.id);
    final brandColor = resource.examType == 'IOE' ? AppConstants.primaryColor : AppConstants.navyColor;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/resources/${resource.id}', extra: resource),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(Icons.picture_as_pdf, color: brandColor, size: 28),
                  if (isCached)
                    const Icon(Icons.check_circle, color: Colors.green, size: 16),
                ],
              ),
              const Spacer(),
              Text(
                resource.title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                resource.subject,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: brandColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  resource.examType,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: brandColor, fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
