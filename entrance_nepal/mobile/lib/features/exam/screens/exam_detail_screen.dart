import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../models/test_model.dart';
import '../providers/exam_session_provider.dart';
import '../../wallet/providers/wallet_provider.dart';

class ExamDetailScreen extends ConsumerWidget {
  final TestModel test;

  const ExamDetailScreen({
    super.key,
    required this.test,
  });

  void _verifyAndStartExam(BuildContext context, WidgetRef ref) async {
    // 1. If test is free, start directly
    if (test.isFree) {
      _showConfirmationDialog(context, ref, isFree: true);
      return;
    }

    // 2. Load wallet balance
    final walletState = ref.read(walletProvider);
    
    walletState.when(
      loading: () => _showLoadingIndicator(context),
      error: (e, s) => _showErrorSnackBar(context, 'Unable to verify credit balance.'),
      data: (wallet) {
        bool hasCredits = false;
        if (test.examType == 'IOE') {
          hasCredits = wallet.ioeCredits > 0 || wallet.comboCredits > 0;
        } else if (test.examType == 'KU') {
          hasCredits = wallet.kuCredits > 0 || wallet.comboCredits > 0;
        }

        if (hasCredits) {
          _showConfirmationDialog(context, ref, isFree: false);
        } else {
          _showNoCreditsDialog(context);
        }
      },
    );
  }

  void _showLoadingIndicator(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppConstants.primaryColor),
    );
  }

  void _showConfirmationDialog(BuildContext context, WidgetRef ref, {required bool isFree}) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Start Practice Exam'),
        content: Text(
          isFree
              ? 'You are about to start a free practice session. The timer will begin running immediately.'
              : 'Starting this premium mock exam will deduct 1 credit of ${test.examType} from your wallet. Are you ready to begin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // close dialog
              
              // Start loading indicator
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (c) => const Center(child: CircularProgressIndicator()),
              );

              await ref.read(examSessionProvider.notifier).startNewSession(test.id);

              if (context.mounted) {
                Navigator.pop(context); // Dismiss loading dialog
                
                final sessionState = ref.read(examSessionProvider);
                if (sessionState != null && sessionState.errorMessage == null) {
                  // Navigate to active exam page
                  context.go('/exam/active');
                } else {
                  _showErrorSnackBar(
                    context, 
                    sessionState?.errorMessage ?? 'Failed to initialize session. Check internet connection.'
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: test.examType == 'IOE' ? AppConstants.primaryColor : AppConstants.navyColor,
            ),
            child: const Text('Start Now'),
          ),
        ],
      ),
    );
  }

  void _showNoCreditsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.stars, color: Colors.amber, size: 48),
        title: const Text('Insufficient Credits'),
        content: Text(
          'Starting this exam requires 1 ${test.examType} Credit. Your wallet currently has 0 available. Please load credits to proceed.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Maybe Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // close dialog
              context.push('/buy-tests'); // redirect
            },
            child: const Text('Get Credits'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brandColor = test.examType == 'IOE' ? AppConstants.primaryColor : AppConstants.navyColor;

    return Scaffold(
      appBar: AppBar(
        title: Text('${test.examType} Mock Details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Head card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [brandColor, brandColor.withOpacity(0.85)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      test.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'This is an authentic ${test.examType} full syllabus mock prep paper designed by academic entrance mentors in Nepal.',
                      style: const TextStyle(color: Colors.white80, fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),

            // Exam specs
            const Text(
              'Exam Configurations',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
            ),
            const SizedBox(height: 12),
            _buildSpecRow(Icons.timer_outlined, 'Duration', '${test.durationMinutes} Minutes (2 Hours)'),
            _buildSpecRow(Icons.help_outline, 'Total Questions', '${test.questionCount} Multiple Choice Questions'),
            _buildSpecRow(Icons.subject, 'Subjects Included', 'Physics, Chemistry, Mathematics, English'),
            const SizedBox(height: 25),

            // Scoring patterns
            const Text(
              'Scoring System & Penalties',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppConstants.navyColor),
            ),
            const SizedBox(height: 12),
            if (test.examType == 'IOE') ...[
              _buildScoringCard(
                title: 'IOE Marking Schema (With Penalty)',
                description: 'Every correct question awards 1 mark. Incorrect answers trigger negative marking, deducting -0.25 marks. Skipped questions award 0 marks.',
                details: '✅ +1 Correct  |  ❌ -0.25 Incorrect  |  — 0 Skipped',
                color: AppConstants.primaryColor,
              ),
            ] else ...[
              _buildScoringCard(
                title: 'KU Marking Schema (No Penalty)',
                description: 'Every correct question awards 1 mark. Incorrect answers do not trigger any penalties or score drops. Skipped questions award 0 marks.',
                details: '✅ +1 Correct  |  ❌ 0 Penalty  |  — 0 Skipped',
                color: AppConstants.navyColor,
              ),
            ],
            const SizedBox(height: 40),

            // Action button
            ElevatedButton(
              onPressed: () => _verifyAndStartExam(context, ref),
              style: ElevatedButton.styleFrom(
                backgroundColor: brandColor,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(
                'Start Preparation Exam',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecRow(IconData icon, String title, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[600], size: 20),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
              const SizedBox(height: 2),
              Text(val, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScoringCard({
    required String title,
    required String description,
    required String details,
    required Color color,
  }) {
    return Card(
      elevation: 0,
      color: color.withOpacity(0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withOpacity(0.2), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                details,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
