import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'teacher_provider.dart';
import 'quiz_results_screen.dart';

class ClassQuizResultsScreen extends ConsumerStatefulWidget {
  final dynamic classId;
  final String className;

  const ClassQuizResultsScreen({
    super.key,
    required this.classId,
    required this.className,
  });

  @override
  ConsumerState<ClassQuizResultsScreen> createState() => _ClassQuizResultsScreenState();
}

class _ClassQuizResultsScreenState extends ConsumerState<ClassQuizResultsScreen> {
  List<dynamic> _quizzes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchQuizzes();
  }

  Future<void> _fetchQuizzes() async {
    setState(() => _isLoading = true);
    final quizzes = await ref.read(teacherProvider.notifier).fetchQuizzesByClass(widget.classId);
    if (mounted) {
      setState(() {
        _quizzes = quizzes;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.className),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _quizzes.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: _quizzes.length,
                  itemBuilder: (context, index) {
                    final quiz = _quizzes[index];
                    return _QuizResultItem(
                      quiz: quiz,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TeacherQuizResultsScreen(
                              quizId: quiz['id'],
                              quizTitle: quiz['title'],
                              classId: widget.classId,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment_outlined, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 16),
          const Text('No quizzes found for this class', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

class _QuizResultItem extends StatelessWidget {
  final dynamic quiz;
  final VoidCallback onTap;

  const _QuizResultItem({required this.quiz, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.quiz_outlined, color: Colors.blue),
        ),
        title: Text(
          quiz['title'] ?? 'Unnamed Quiz',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text('Status: ${quiz['status']?.toUpperCase() ?? 'N/A'}'),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      ),
    );
  }
}
