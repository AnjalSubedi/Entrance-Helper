import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import '../../../core/constants/app_constants.dart';
import '../models/resource_model.dart';
import '../providers/resource_provider.dart';

class ResourceDetailScreen extends ConsumerStatefulWidget {
  final ResourceModel resource;

  const ResourceDetailScreen({
    super.key,
    required this.resource,
  });

  @override
  ConsumerState<ResourceDetailScreen> createState() => _ResourceDetailScreenState();
}

class _ResourceDetailScreenState extends ConsumerState<ResourceDetailScreen> {
  bool _showPdfInline = false;
  String? _filePath;

  void _triggerDownload() async {
    final notifier = ref.read(downloadProvider(widget.resource.id).notifier);
    final path = await notifier.downloadResource(widget.resource);

    if (path != null && mounted) {
      setState(() {
        _filePath = path;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File downloaded & saved to local cache!'), backgroundColor: Colors.green),
      );
    }
  }

  void _triggerView() async {
    final notifier = ref.read(downloadProvider(widget.resource.id).notifier);
    final path = await notifier.downloadResource(widget.resource);

    if (path != null && mounted) {
      setState(() {
        _filePath = path;
        _showPdfInline = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCached = ref.watch(cacheProvider.notifier).isCached(widget.resource.id);
    final downloadState = ref.watch(downloadProvider(widget.resource.id));
    final brandColor = widget.resource.examType == 'IOE' ? AppConstants.primaryColor : AppConstants.navyColor;

    if (_showPdfInline && _filePath != null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.resource.title),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => setState(() => _showPdfInline = false),
          ),
        ),
        body: PDFView(
          filePath: _filePath!,
          enableSwipe: true,
          swipeHorizontal: false,
          autoSpacing: true,
          pageFling: true,
          onError: (error) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error displaying PDF: $error'), backgroundColor: AppConstants.primaryColor),
            );
          },
        ),
      );
    }

    final sizeStr = widget.resource.fileSize != null 
        ? '${(widget.resource.fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB' 
        : 'Free PDF';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resource Details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    Icon(Icons.picture_as_pdf, color: brandColor, size: 64),
                    const SizedBox(height: 16),
                    Text(
                      widget.resource.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppConstants.navyColor),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${widget.resource.subject} • ${widget.resource.type} • $sizeStr',
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    // Cache tag status
                    if (isCached)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          border: Border.all(color: Colors.green[200]!),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.offline_pin, color: Colors.green, size: 14),
                            SizedBox(width: 4),
                            Text(
                              'Offline Access Enabled',
                              style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber[50],
                          border: Border.all(color: Colors.amber[200]!),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.wifi, color: Colors.amber, size: 14),
                            SizedBox(width: 4),
                            Text(
                              'Requires Internet to Load',
                              style: TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),

            // Metadata Lists
            const Text(
              'Resource Metadata',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
            ),
            const SizedBox(height: 12),
            _buildMetaRow(Icons.account_tree_outlined, 'Syllabus/Exam Target', widget.resource.examType),
            _buildMetaRow(Icons.menu_book, 'Subject Classification', widget.resource.subject),
            _buildMetaRow(Icons.calendar_today, 'Academic Release Year', widget.resource.year?.toString() ?? '2024'),
            const SizedBox(height: 35),

            // Active downloading indicators
            if (downloadState.isDownloading) ...[
              Center(
                child: Column(
                  children: [
                    LinearProgressIndicator(
                      value: downloadState.progress,
                      valueColor: AlwaysStoppedAnimation<Color>(brandColor),
                      backgroundColor: Colors.grey[200],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Downloading PDF: ${(downloadState.progress * 100).toStringAsFixed(0)}%',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: brandColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
            ],

            // Action Buttons
            ElevatedButton.icon(
              onPressed: downloadState.isDownloading ? null : _triggerView,
              icon: const Icon(Icons.chrome_reader_mode_outlined),
              label: const Text('View Inline PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: brandColor,
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
            const SizedBox(height: 12),
            if (!isCached)
              OutlinedButton.icon(
                onPressed: downloadState.isDownloading ? null : _triggerDownload,
                icon: const Icon(Icons.download_for_offline_outlined),
                label: const Text('Download for Offline Use'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  side: BorderSide(color: brandColor),
                ),
              )
            else
              ElevatedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.offline_pin, color: Colors.green),
                label: const Text('PDF Saved Offline'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[50],
                  disabledBackgroundColor: Colors.green[50],
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaRow(IconData icon, String title, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[600], size: 18),
          const SizedBox(width: 12),
          Text(title, style: TextStyle(color: Colors.grey[500], fontSize: 13)),
          const Spacer(),
          Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
        ],
      ),
    );
  }
}
