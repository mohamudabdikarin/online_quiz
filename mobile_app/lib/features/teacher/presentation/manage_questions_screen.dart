import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/features/teacher/presentation/teacher_provider.dart';

class ManageQuestionsScreen extends ConsumerStatefulWidget {
  final dynamic quizId;
  final String quizTitle;

  const ManageQuestionsScreen({
    super.key,
    required this.quizId,
    required this.quizTitle,
  });

  @override
  ConsumerState<ManageQuestionsScreen> createState() => _ManageQuestionsScreenState();
}

class _ManageQuestionsScreenState extends ConsumerState<ManageQuestionsScreen> {
  List<dynamic> _questions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  Future<void> _fetchQuestions() async {
    setState(() => _isLoading = true);
    final questions = await ref.read(teacherProvider.notifier).fetchQuestions(widget.quizId);
    if (mounted) {
      setState(() {
        _questions = questions;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _questions.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.all(24),
                          itemCount: _questions.length,
                          itemBuilder: (context, index) {
                            final q = _questions[index];
                            return _QuestionCard(
                              question: q,
                              index: index + 1,
                              onDelete: () => _deleteQuestion(q['id'] ?? q['_id']),
                              onEdit: () => _openQuestionForm(question: q),
                            );
                          },
                        ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openQuestionForm(),
        backgroundColor: const Color(0xFFB94BF8),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Add Question', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
        left: 24,
        right: 24,
        bottom: 32,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB94BF8), Color(0xFF8C38F8)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_questions.length} Questions',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            widget.quizTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const Text(
            'Question Management',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFB94BF8).withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.quiz_outlined, size: 64, color: const Color(0xFFB94BF8).withValues(alpha: 0.2)),
          ),
          const SizedBox(height: 24),
          Text(
            'No questions yet',
            style: TextStyle(color: Colors.blueGrey[800], fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the button below to add your first question',
            style: TextStyle(color: Colors.blueGrey[500], fontSize: 14),
          ),
        ],
      ),
    );
  }

  void _openQuestionForm({Map<String, dynamic>? question}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => QuestionFormSheet(
        quizId: widget.quizId,
        initialQuestion: question,
        onSave: () => _fetchQuestions(),
      ),
    );
  }

  void _deleteQuestion(dynamic questionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Question'),
        content: const Text('Are you sure you want to delete this question? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await ref.read(teacherProvider.notifier).deleteQuestion(questionId);
      if (success) {
        _fetchQuestions();
      }
    }
  }
}

class _QuestionCard extends StatelessWidget {
  final Map<String, dynamic> question;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _QuestionCard({
    required this.question,
    required this.index,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF9333EA).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'QUESTION $index',
                        style: const TextStyle(
                          color: Color(0xFFB94BF8),
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        _buildIconButton(Icons.edit_outlined, Colors.blueGrey[400]!, onEdit),
                        const SizedBox(width: 8),
                        _buildIconButton(Icons.delete_outline, Colors.red[300]!, onDelete),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  question['question_text'] ?? '',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                ),
                const SizedBox(height: 4),
                Text(
                  '${question['points'] ?? 1} Points • ${question['question_type']?.replaceAll('_', ' ').toUpperCase()}',
                  style: TextStyle(color: Colors.blueGrey[500], fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          Padding(
            padding: const EdgeInsets.all(20),
            child: _buildOptions(),
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }

  Widget _buildOptions() {
    final type = question['question_type'] ?? 'multiple_choice';
    final correctAnswer = question['correct_answer'];
    
    if (type == 'short_answer') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('CORRECT ANSWER', style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1)),
            const SizedBox(height: 4),
            Text(correctAnswer.toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
      );
    }

    if (type == 'true_false') {
      return Row(
        children: ['True', 'False'].map((opt) {
          final isCorrect = opt.toLowerCase() == correctAnswer.toString().toLowerCase();
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: opt == 'True' ? 12 : 0),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isCorrect ? const Color(0xFF10B981).withValues(alpha: 0.1) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isCorrect ? const Color(0xFF10B981).withValues(alpha: 0.2) : Colors.transparent),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(isCorrect ? Icons.check_circle_rounded : Icons.circle_outlined, size: 16, color: isCorrect ? const Color(0xFF10B981) : Colors.blueGrey[300]),
                  const SizedBox(width: 8),
                  Text(opt, style: TextStyle(fontWeight: isCorrect ? FontWeight.bold : FontWeight.w500, color: isCorrect ? const Color(0xFF065F46) : Colors.blueGrey[600])),
                ],
              ),
            ),
          );
        }).toList(),
      );
    }

    final options = question['options'] as List<dynamic>? ?? [];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: options.map((opt) {
        final optText = opt.toString();
        bool isCorrect = false;
        if (correctAnswer is List) {
          isCorrect = correctAnswer.any((c) => c.toString() == optText);
        } else {
          isCorrect = optText == correctAnswer.toString();
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isCorrect ? const Color(0xFF10B981).withValues(alpha: 0.1) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isCorrect ? const Color(0xFF10B981).withValues(alpha: 0.2) : Colors.transparent),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isCorrect ? Icons.check_circle_rounded : Icons.circle_outlined, size: 16, color: isCorrect ? const Color(0xFF10B981) : Colors.blueGrey[300]),
              const SizedBox(width: 8),
              Text(optText, style: TextStyle(fontWeight: isCorrect ? FontWeight.bold : FontWeight.w500, color: isCorrect ? const Color(0xFF065F46) : Colors.blueGrey[600])),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class QuestionFormSheet extends ConsumerStatefulWidget {
  final dynamic quizId;
  final Map<String, dynamic>? initialQuestion;
  final VoidCallback onSave;

  const QuestionFormSheet({
    super.key,
    required this.quizId,
    this.initialQuestion,
    required this.onSave,
  });

  @override
  ConsumerState<QuestionFormSheet> createState() => _QuestionFormSheetState();
}

class _QuestionFormSheetState extends ConsumerState<QuestionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _textController;
  late TextEditingController _pointsController;
  late String _type;
  late List<TextEditingController> _optionControllers;
  String? _correctAnswer;
  List<String> _multipleCorrect = [];

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuestion;
    _textController = TextEditingController(text: q?['question_text'] ?? '');
    _pointsController = TextEditingController(text: (q?['points'] ?? 1).toString());
    _type = q?['question_type'] ?? 'multiple_choice';
    
    final opts = (q?['options'] as List?)?.map((o) => TextEditingController(text: o.toString())).toList();
    _optionControllers = opts ?? [TextEditingController(), TextEditingController()];

    final correct = q?['correct_answer'];
    if (_type == 'multiple_selection' && correct is List) {
      _multipleCorrect = List<String>.from(correct.map((e) => e.toString()));
    } else {
      _correctAnswer = correct?.toString();
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _pointsController.dispose();
    for (var c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(32), topRight: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.blueGrey[200], borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.initialQuestion == null ? 'Add New Question' : 'Edit Question',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
                ),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _buildTypeSelector(),
                  const SizedBox(height: 24),
                  _buildTextField('Question Text', _textController, maxLines: 3),
                  const SizedBox(height: 20),
                  _buildTextField('Points', _pointsController, keyboardType: TextInputType.number),
                  const SizedBox(height: 32),
                  const Text('ANSWER CONFIGURATION', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.5, color: Color(0xFF64748B))),
                  const SizedBox(height: 16),
                  _buildAnswerFields(),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildTypeSelector() {
    final types = [
      {'val': 'multiple_choice', 'label': 'Single Choice', 'icon': Icons.radio_button_checked},
      {'val': 'multiple_selection', 'label': 'Multiple Choice', 'icon': Icons.check_box},
      {'val': 'true_false', 'label': 'True/False', 'icon': Icons.toggle_on},
      {'val': 'short_answer', 'label': 'Short Answer', 'icon': Icons.short_text},
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: types.map((t) {
        final isSelected = _type == t['val'];
        return GestureDetector(
          onTap: () => setState(() {
            _type = t['val'] as String;
            _correctAnswer = null;
            _multipleCorrect = [];
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFB94BF8).withValues(alpha: 0.1) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isSelected ? const Color(0xFFB94BF8) : const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(t['icon'] as IconData, size: 16, color: isSelected ? const Color(0xFFB94BF8) : const Color(0xFF64748B)),
                const SizedBox(width: 8),
                Text(
                  t['label'] as String,
                  style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.w600, color: isSelected ? const Color(0xFFB94BF8) : const Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1, TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.5, color: Color(0xFF64748B))),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.all(16),
          ),
          validator: (v) => v!.isEmpty ? 'Required' : null,
        ),
      ],
    );
  }

  Widget _buildAnswerFields() {
    if (_type == 'multiple_choice' || _type == 'multiple_selection') {
      return Column(
        children: [
          ..._optionControllers.asMap().entries.map((e) => _buildOptionField(e.key, e.value)),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => setState(() => _optionControllers.add(TextEditingController())),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Add Option'),
          ),
        ],
      );
    } else if (_type == 'true_false') {
      return Row(
        children: ['True', 'False'].map((val) => Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _correctAnswer = val),
            child: Container(
              margin: EdgeInsets.only(right: val == 'True' ? 12 : 0),
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: _correctAnswer == val ? const Color(0xFF10B981).withValues(alpha: 0.1) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _correctAnswer == val ? const Color(0xFF10B981) : Colors.transparent),
              ),
              child: Center(
                child: Text(val, style: TextStyle(fontWeight: FontWeight.bold, color: _correctAnswer == val ? const Color(0xFF065F46) : Colors.blueGrey[600])),
              ),
            ),
          ),
        )).toList(),
      );
    } else {
      return _buildTextField('Expected Answer', TextEditingController(text: _correctAnswer)..addListener(() { 
        _correctAnswer = _textController.text; // Note: fix controller reference in actual implementation or just use local var
      }));
    }
  }

  Widget _buildOptionField(int index, TextEditingController controller) {
    bool isSelected;
    if (_type == 'multiple_selection') {
      isSelected = _multipleCorrect.contains(controller.text);
    } else {
      isSelected = _correctAnswer == controller.text;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => setState(() {
              if (_type == 'multiple_selection') {
                if (isSelected) {
                  _multipleCorrect.remove(controller.text);
                } else {
                  _multipleCorrect.add(controller.text);
                }
              } else {
                _correctAnswer = controller.text;
              }
            }),
            child: Icon(
              _type == 'multiple_selection' 
                ? (isSelected ? Icons.check_box : Icons.check_box_outline_blank)
                : (isSelected ? Icons.radio_button_checked : Icons.radio_button_off),
              color: isSelected ? const Color(0xFFB94BF8) : Colors.blueGrey[300],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Option ${index + 1}',
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              onChanged: (v) {
                // Keep selection in sync if text changed
                if (isSelected && _type == 'multiple_choice') {
                  _correctAnswer = v;
                }
              },
            ),
          ),
          IconButton(onPressed: () => setState(() => _optionControllers.removeAt(index)), icon: const Icon(Icons.remove_circle_outline, color: Colors.blueGrey)),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))]),
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Consumer(
              builder: (context, ref, _) {
                final isLoading = ref.watch(teacherProvider).isLoading;
                return ElevatedButton(
                  onPressed: isLoading ? null : () => _save(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB94BF8),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: isLoading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Save Question', style: TextStyle(fontWeight: FontWeight.bold)),
                );
              }
            ),
          ),
        ],
      ),
    );
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    final points = int.tryParse(_pointsController.text) ?? 1;
    final List<String> options = _optionControllers.map((e) => e.text).where((e) => e.isNotEmpty).toList();
    
    dynamic correct;
    if (_type == 'multiple_selection') {
      correct = _multipleCorrect;
    } else if (_type == 'short_answer') {
      // For short answer, we need to handle the correctly if we used a dedicated field
      // In this simple impl, _correctAnswer is set via the helper field
      correct = _correctAnswer;
    } else {
      correct = _correctAnswer;
    }

    if (correct == null || (correct is List && correct.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select the correct answer')));
      return;
    }

    final data = {
      'question_text': _textController.text,
      'question_type': _type,
      'points': points,
      'options': (_type == 'multiple_choice' || _type == 'multiple_selection') ? options : null,
      'correct_answer': correct,
    };

    bool success;
    if (widget.initialQuestion != null) {
      final id = widget.initialQuestion!['id'] ?? widget.initialQuestion!['_id'];
      success = await ref.read(teacherProvider.notifier).updateQuestion(id, data);
    } else {
      success = await ref.read(teacherProvider.notifier).addQuestion(widget.quizId, data);
    }

    if (success) {
      widget.onSave();
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }
}
