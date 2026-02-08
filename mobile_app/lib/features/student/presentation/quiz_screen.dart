import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/core/utils/responsive.dart';
import 'student_provider.dart';
import 'quiz_timer.dart';
import 'question_widgets.dart';
import 'results_screen.dart';
import '../../auth/presentation/landing_screen.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  int _currentIndex = 0;
  DateTime _questionStartTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _questionStartTime = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final studentState = ref.watch(studentProvider);
    final questions = studentState.questions;

    if (questions == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (questions.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.info_outline, size: 80, color: Colors.blue),
                const SizedBox(height: 24),
                const Text(
                  'NO QUESTIONS',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text(
                  'This quiz does not have any questions yet. Please wait for your instructor or contact support.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final question = questions[_currentIndex];
    final questionType = (question['question_type'] ?? 'multiple_choice').toString().toLowerCase();

    if (studentState.isBlocked) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.block, size: 80, color: Colors.red),
              const SizedBox(height: 24),
              const Text('ACCESS REVOKED', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const Padding(
                padding: EdgeInsets.all(24.0),
                child: Text('An administrator has blocked your access to this exam.', textAlign: TextAlign.center),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LandingScreen()),
                  (route) => false,
                ),
                child: const Text('Return to Login'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Stack(
            children: [
              Column(
                children: [
                  // Premium Header
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 20,
                      bottom: Responsive.isMobile(context) ? 60 : 100,
                      left: 16,
                      right: 16,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
                      ),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(40),
                        bottomRight: Radius.circular(40),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Spacer(),
                        Column(
                          children: [
                            Text(
                              (studentState.currentQuiz?['quiz_title'] ?? 'Quiz').toString().toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${studentState.answers.length}/${questions.length} Question Answered',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                              ],
                            ),
                            const Spacer(),
                            if (studentState.remainingTime != null)
                              QuizTimer(
                                durationMinutes: studentState.currentQuiz!['time_limit'] ?? 30,
                                remainingOverride: studentState.remainingTime,
                                onTimeUp: () {
                                  ref.read(studentProvider.notifier).finishExam();
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(builder: (context) => const ResultsScreen()),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
              Positioned.fill(
                top: MediaQuery.of(context).padding.top + (Responsive.isMobile(context) ? 140 : 180),
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 20,
                        offset: Offset(0, -5),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E88E5).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Question: ${_currentIndex + 1}/${questions.length}',
                              style: const TextStyle(
                                color: Color(0xFF1E88E5),
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Text(
                        question['question_text'] ?? '',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                        textAlign: TextAlign.start,
                      ),
                      const SizedBox(height: 40),
                      Expanded(
                        child: SingleChildScrollView(
                          child: _buildQuestionEntry(questionType, question),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          if (_currentIndex > 0)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: OutlinedButton(
                                  onPressed: () {
                                    setState(() {
                                      _currentIndex--;
                                      _questionStartTime = DateTime.now();
                                    });
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF1E88E5),
                                    side: const BorderSide(color: Color(0xFF1E88E5), width: 2),
                                    padding: const EdgeInsets.symmetric(vertical: 18),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: const Text('PREVIOUS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                                ),
                              ),
                            ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF1E88E5).withValues(alpha: 0.3),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton(
                                  onPressed: () {
                                    if (_currentIndex < questions.length - 1) {
                                      setState(() {
                                        _currentIndex++;
                                        _questionStartTime = DateTime.now();
                                      });
                                    } else {
                                      _showFinishDialog();
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    foregroundColor: Colors.white,
                                    shadowColor: Colors.transparent,
                                    padding: const EdgeInsets.symmetric(vertical: 18),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: Text(
                                    _currentIndex < questions.length - 1 ? 'NEXT' : 'FINISH QUIZ',
                                    style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              if (studentState.isPaused)
                Container(
                  color: Colors.black54,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(color: Colors.white),
                        const SizedBox(height: 20),
                        const Text(
                          'EXAM PAUSED',
                          style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const Text(
                          'Please wait for the instructor to resume.',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getRobustType(Map<String, dynamic> question) {
    // 1. EXTRACT RAW TYPE FROM ALL POSSIBLE KEYS
    final rawType = (
      question['question_type'] ?? 
      question['questionType'] ?? 
      question['type'] ?? 
      ''
    ).toString().toLowerCase();
    
    // 2. CHECK OPTIONS PRESENCE (Primary indicator for MCQ/Multi-selection)
    final optionsRaw = question['options'] ?? question['choices'] ?? question['question_options'] ?? question['answer_options'];
    
    List<dynamic> options = [];
    if (optionsRaw is List) {
      options = optionsRaw;
    } else if (optionsRaw is String) {
      if (optionsRaw.startsWith('[') && optionsRaw.endsWith(']')) {
        try {
          options = (json.decode(optionsRaw) as List?) ?? [];
        } catch (_) {
          options = optionsRaw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        }
      } else {
        options = optionsRaw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
    }
    final hasOptions = options.isNotEmpty;
    
    // 3. LOGIC FOR MULTIPLE SELECTION
    if (rawType.contains('selection') || 
        (rawType.contains('select') && !rawType.contains('choice')) || 
        rawType.contains('checkbox') || 
        rawType == '4') {
      return 'multiple_selection';
    }
    
    // 4. LOGIC FOR SINGLE CHOICE
    if (rawType.contains('choice') || 
        rawType == 'mcq' || 
        rawType == 'radio' || 
        rawType == 'single' ||
        rawType == '1' ||
        (hasOptions && !rawType.contains('true') && !rawType.contains('false'))) {
      return 'multiple_choice';
    }
    
    // 5. LOGIC FOR TRUE/FALSE
    if (rawType.contains('true') || 
        rawType.contains('false') || 
        rawType == 'tf' || 
        rawType == 'boolean' ||
        rawType == '2') {
      return 'true_false';
    }

    // 6. FALLBACK: If it has options but none of the above matched, it's MCQ
    if (hasOptions) return 'multiple_choice';

    return 'short_answer';
  }

  Widget _buildQuestionEntry(String _, Map<String, dynamic> question) {
    final type = _getRobustType(question);
    final initialAnswer = ref.read(studentProvider).answers[question['id']];
    
    void handleAnswer(dynamic val) {
      final timeTaken = DateTime.now().difference(_questionStartTime).inSeconds;
      ref.read(studentProvider.notifier).saveAnswer(question['id'], val, timeTaken);
    }

    if (type == 'multiple_choice' || type == 'multiple_selection') {
      return MultipleChoiceWidget(
        key: ValueKey('mc_${question['id']}'),
        question: question,
        initialAnswer: initialAnswer,
        onAnswerChanged: handleAnswer,
      );
    } else if (type == 'true_false') {
      return TrueFalseWidget(
        key: ValueKey('tf_${question['id']}'),
        initialAnswer: initialAnswer,
        onAnswerChanged: handleAnswer,
      );
    } else {
      return ShortAnswerWidget(
        key: ValueKey('sa_${question['id']}'),
        initialAnswer: initialAnswer,
        onAnswerChanged: handleAnswer,
      );
    }
  }

  void _showFinishDialog({bool isAuto = false}) {
    showDialog(
      context: context,
      barrierDismissible: !isAuto,
      builder: (context) => _buildBeautifulDialog(
        title: isAuto ? 'Time is Up!' : 'Finish Quiz?',
        content: isAuto 
          ? 'Your answers have been saved and the quiz is closing.' 
          : 'Are you sure you want to submit your answers? This cannot be undone.',
        confirmLabel: isAuto ? 'Okay' : 'Submit Answers',
        icon: isAuto ? Icons.timer_off_rounded : Icons.check_circle_rounded,
        onConfirm: () {
          ref.read(studentProvider.notifier).finishExam();
          Navigator.pushAndRemoveUntil(
            context, 
            MaterialPageRoute(builder: (context) => const ResultsScreen()),
            (route) => false
          );
        },
      ),
    );
  }

  Widget _buildBeautifulDialog({
    required String title,
    required String content,
    required IconData icon,
    required String confirmLabel,
    required VoidCallback onConfirm,
  }) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E88E5).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF1E88E5), size: 40),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: const TextStyle(fontSize: 16, color: Color(0xFF64748B), height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF1E88E5), Color(0xFF1565C0)]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ElevatedButton(
                      onPressed: onConfirm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(confirmLabel, style: const TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
