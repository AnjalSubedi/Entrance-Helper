import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../providers/exam_session_provider.dart';
import '../models/question_model.dart';

class ActiveExamScreen extends ConsumerStatefulWidget {
  const ActiveExamScreen({super.key});

  @override
  ConsumerState<ActiveExamScreen> createState() => _ActiveExamScreenState();
}

class _ActiveExamScreenState extends ConsumerState<ActiveExamScreen> with SingleTickerProviderStateMixin {
  late AnimationController _timerPulseController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _drawerFilter = 'ALL'; // ALL | ANSWERED | UNANSWERED | FLAGGED

  @override
  void initState() {
    super.initState();
    _timerPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timerPulseController.dispose();
    super.dispose();
  }

  // Timer HH:MM:SS format
  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  Color _getSubjectColor(String subject) {
    switch (subject) {
      case 'Physics':
        return Colors.blue[700]!;
      case 'Chemistry':
        return Colors.green[700]!;
      case 'Maths':
        return Colors.orange[800]!;
      case 'English':
        return Colors.purple[700]!;
      default:
        return Colors.grey[700]!;
    }
  }

  void _handleNext(ExamSessionState state, bool isIOE) {
    final currentQ = state.questions[state.currentIndex];
    final hasAnswered = state.responses.containsKey(currentQ.id);

    if (isIOE && !hasAnswered) {
      // Trigger IOE Skip Warning Bottom Sheet
      _showSkipWarning(context, () {
        ref.read(examSessionProvider.notifier).nextQuestion();
      });
    } else {
      ref.read(examSessionProvider.notifier).nextQuestion();
    }
  }

  void _showSkipWarning(BuildContext context, VoidCallback onSkip) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 28),
                    SizedBox(width: 8),
                    Text(
                      'Unattempted Question Warning',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  "⚠️ You haven't selected an option for this question.\n"
                  "Guessing incorrectly on IOE exams will cost you a penalty of -0.25 marks. Skipping safely costs 0 marks.",
                  style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.4),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context); // dismiss bottomsheet
                          onSkip(); // perform skip
                        },
                        child: const Text('Skip Safely'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context), // dismiss, let them answer
                        style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
                        child: const Text('Answer Now'),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSubmitDialog(ExamSessionState state) {
    final totalQ = state.questions.length;
    final answeredQ = state.responses.length;
    final unansweredQ = totalQ - answeredQ;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit Practice Exam?'),
        content: Text(
          'You have completed $answeredQ of $totalQ questions. '
          '${unansweredQ > 0 ? "There are $unansweredQ unanswered questions remaining." : "All questions have been answered."}\n\n'
          'Are you sure you want to finalize and submit this exam session for grading?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // close dialog
              
              // Load submit state indicator
              showDialog(
                context: this.context,
                barrierDismissible: false,
                builder: (c) => const Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Grading exam & calculating percentile...', style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              );

              final result = await ref.read(examSessionProvider.notifier).submitExam();

              if (this.mounted) {
                Navigator.pop(this.context); // close loader
                
                if (result != null) {
                  final sessionId = result['sessionId'] as String;
                  // Navigate to results screen
                  this.context.go('/exam/results/$sessionId');
                } else {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text('Submission failed. Check network.'),
                      backgroundColor: AppConstants.primaryColor,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Confirm Submit'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(examSessionProvider);

    if (state == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isLowTime = state.timeRemaining.inMinutes < 5;
    final isIOE = state.questions.isNotEmpty && state.questions[0].chapter.isNotEmpty; // simple meta check or pass examType

    final currentQuestionIndex = state.currentIndex;
    final currentQ = state.questions[currentQuestionIndex];
    final selectedOption = state.responses[currentQ.id];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.grey[50],
      endDrawer: _buildNavigationDrawer(state),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Container(
            color: AppConstants.navyColor,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                const Text(
                  'Entrance Nepal',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.5),
                ),
                const Spacer(),
                Text(
                  'Q ${currentQuestionIndex + 1}/${state.questions.length}',
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const Spacer(),
                // Timer
                AnimatedBuilder(
                  animation: _timerPulseController,
                  builder: (context, child) {
                    final pulseVal = _timerPulseController.value;
                    final textStyle = TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isLowTime 
                          ? Color.lerp(Colors.red[700], Colors.red[300], pulseVal)
                          : Colors.white,
                    );
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isLowTime ? Colors.red[900]!.withOpacity(0.3) : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(_formatDuration(state.timeRemaining), style: textStyle),
                    );
                  },
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.grid_on, color: Colors.white),
                  onPressed: () => _scaffoldKey.currentState!.openEndDrawer(),
                )
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (state.isSyncing)
              const LinearProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                minHeight: 2,
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Subject and chapter chip row
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _getSubjectColor(currentQ.subject),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            currentQ.subject,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (state.flagged.contains(currentQ.id))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.amber[100],
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.flag, color: Colors.amber[800], size: 12),
                                const SizedBox(width: 4),
                                Text(
                                  'Flagged',
                                  style: TextStyle(color: Colors.amber[800], fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Question text
                    Text(
                      currentQ.questionText,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 30),

                    // Options list
                    _buildOptionCard(0, 'A. ', currentQ.optionA, selectedOption),
                    const SizedBox(height: 12),
                    _buildOptionCard(1, 'B. ', currentQ.optionB, selectedOption),
                    const SizedBox(height: 12),
                    _buildOptionCard(2, 'C. ', currentQ.optionC, selectedOption),
                    const SizedBox(height: 12),
                    _buildOptionCard(3, 'D. ', currentQ.optionD, selectedOption),

                    if (selectedOption != null) ...[
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => ref.read(examSessionProvider.notifier).clearOption(),
                          icon: const Icon(Icons.clear, size: 16, color: Colors.grey),
                          label: const Text('Clear Selection', style: TextStyle(color: Colors.grey, fontSize: 13)),
                        ),
                      )
                    ]
                  ],
                ),
              ),
            ),

            // Bottom Actions Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, -2)),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Prev
                  OutlinedButton(
                    onPressed: currentQuestionIndex > 0 
                        ? () => ref.read(examSessionProvider.notifier).prevQuestion()
                        : null,
                    child: const Text('← Prev'),
                  ),

                  // Flag toggle
                  IconButton(
                    icon: Icon(
                      state.flagged.contains(currentQ.id) ? Icons.flag : Icons.flag_outlined,
                      color: state.flagged.contains(currentQ.id) ? Colors.amber[800] : Colors.grey,
                    ),
                    onPressed: () => ref.read(examSessionProvider.notifier).toggleFlag(),
                  ),

                  // Submit or Next
                  if (currentQuestionIndex == state.questions.length - 1)
                    ElevatedButton(
                      onPressed: () => _showSubmitDialog(state),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      child: const Text('Submit Exam', style: TextStyle(fontWeight: FontWeight.bold)),
                    )
                  else
                    ElevatedButton(
                      onPressed: () => _handleNext(state, isIOE),
                      child: const Text('Next →'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard(int index, String label, String text, int? selectedIndex) {
    final isSelected = selectedIndex == index;
    final notifier = ref.read(examSessionProvider.notifier);

    return InkWell(
      onTap: () => notifier.selectOption(index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppConstants.primaryColor : Colors.white,
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey[300]!,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.black54,
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontSize: 14.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Side Question Grid Navigation Drawer
  Widget _buildNavigationDrawer(ExamSessionState state) {
    // Filters questions based on selection
    List<Map<String, dynamic>> filteredList = [];
    for (int i = 0; i < state.questions.length; i++) {
      final q = state.questions[i];
      final isAnswered = state.responses.containsKey(q.id);
      final isFlagged = state.flagged.contains(q.id);
      
      bool include = false;
      if (_drawerFilter == 'ALL') {
        include = true;
      } else if (_drawerFilter == 'ANSWERED' && isAnswered) {
        include = true;
      } else if (_drawerFilter == 'UNANSWERED' && !isAnswered) {
        include = true;
      } else if (_drawerFilter == 'FLAGGED' && isFlagged) {
        include = true;
      }

      if (include) {
        filteredList.add({'q': q, 'index': i, 'answered': isAnswered, 'flagged': isFlagged});
      }
    }

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            // Drawer headers
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  const Text('Question Navigator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
            ),
            const Divider(height: 1),

            // Tabs / Filters
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('ALL', 'All'),
                    const SizedBox(width: 4),
                    _buildFilterChip('ANSWERED', 'Answered'),
                    const SizedBox(width: 4),
                    _buildFilterChip('UNANSWERED', 'Unanswered'),
                    const SizedBox(width: 4),
                    _buildFilterChip('FLAGGED', 'Flagged'),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),

            // 10x10 Grid
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16.0),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: filteredList.length,
                itemBuilder: (context, index) {
                  final item = filteredList[index];
                  final qIndex = item['index'] as int;
                  final isAnswered = item['answered'] as bool;
                  final isFlagged = item['flagged'] as bool;
                  final isCurrent = qIndex == state.currentIndex;

                  Color boxColor = Colors.grey[200]!;
                  Color textColor = Colors.black87;

                  if (isCurrent) {
                    boxColor = AppConstants.primaryColor;
                    textColor = Colors.white;
                  } else if (isFlagged) {
                    boxColor = Colors.amber[400]!;
                    textColor = Colors.black87;
                  } else if (isAnswered) {
                    boxColor = Colors.green[500]!;
                    textColor = Colors.white;
                  }

                  return InkWell(
                    onTap: () {
                      ref.read(examSessionProvider.notifier).goToQuestion(qIndex);
                      Navigator.pop(context); // dismiss drawer
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: boxColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${qIndex + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: textColor,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Submit floating drawer action
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // close drawer
                  _showSubmitDialog(state);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  minimumSize: const Size(double.infinity, 44),
                ),
                child: const Text('Submit Entire Exam', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String filter, String label) {
    final isSelected = _drawerFilter == filter;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 11, color: isSelected ? Colors.white : Colors.black87)),
      selected: isSelected,
      selectedColor: AppConstants.navyColor,
      backgroundColor: Colors.grey[200],
      onSelected: (val) {
        if (val) {
          setState(() {
            _drawerFilter = filter;
          });
        }
      },
    );
  }
}
