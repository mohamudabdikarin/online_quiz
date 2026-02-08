import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/features/teacher/presentation/teacher_provider.dart';
import 'package:mobile_app/features/teacher/domain/quiz.dart';

class CreateQuizScreen extends ConsumerStatefulWidget {
  final Quiz? quiz;
  final bool isBottomTab;

  const CreateQuizScreen({
    super.key, 
    this.quiz,
    this.isBottomTab = false,
  });

  @override
  ConsumerState<CreateQuizScreen> createState() => _CreateQuizScreenState();
}

class _CreateQuizScreenState extends ConsumerState<CreateQuizScreen> {
  final _formKey = GlobalKey<FormState>();
// ... (rest of simple fields kept as is, skipping lines for brevity if possible, but replace_file_content needs contiguous block. I will target specific blocks)

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController();
  final List<String> _selectedClassIds = [];
  final List<Map<String, dynamic>> _questions = [];

  int _currentStep = 0;
  String? _selectedType;
  int? _editingIndex;

  @override
  void initState() {
    super.initState();
    if (widget.quiz != null) {
      _titleController.text = widget.quiz!.title;
      _descriptionController.text = widget.quiz!.description;
      _durationController.text = widget.quiz!.durationMinutes.toString();
      
      final questions = widget.quiz!.additionalData?['questions'] as List?;
      if (questions != null) {
        _questions.addAll(questions.map((q) => Map<String, dynamic>.from(q)).toList());
      }
      
      final assignedClasses = widget.quiz!.additionalData?['assigned_classes'] as List?;
      if (assignedClasses != null) {
        _selectedClassIds.addAll(assignedClasses.map((id) => id.toString()));
      }
    }
    
    Future.microtask(() {
      if (ref.read(teacherProvider).classes.isEmpty) {
        ref.read(teacherProvider.notifier).fetchClasses();
      }
    });
  }

  // Step 1: Question Form Controllers
  final _questionTextController = TextEditingController();
  final _pointsController = TextEditingController(text: '1');
  final List<TextEditingController> _optionControllers = List.generate(4, (_) => TextEditingController());
  final List<int> _selectedCorrectIndices = [];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _questionTextController.dispose();
    _pointsController.dispose();
    for (var c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }


  void _resetForm() {
    _titleController.clear();
    _descriptionController.clear();
    _durationController.clear();
    _questions.clear();
    _selectedClassIds.clear();
    setState(() => _currentStep = 0);
  }

  void _submit() async {
    if (_questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one question')),
      );
      return;
    }
    if (_selectedClassIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one class')),
      );
      return;
    }

    if (widget.quiz != null) {
      // UPDATE UI
      final success = await ref.read(teacherProvider.notifier).updateQuiz(
        quizId: widget.quiz!.id,
        title: _titleController.text,
        description: _descriptionController.text.isEmpty ? 'No description' : _descriptionController.text,
        duration: int.tryParse(_durationController.text) ?? 30,
        questions: _questions,
        classIds: _selectedClassIds,
      );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quiz updated successfully!')),
        );
        
        if (widget.isBottomTab) {
          _resetForm();
          ref.read(teacherTabIndexProvider.notifier).state = 2; // Switch to My Quizzes
        } else {
          Navigator.pop(context);
        }
      }
    } else {
      // CREATE UI
      final quizId = await ref.read(teacherProvider.notifier).createQuiz(
        title: _titleController.text,
        description: _descriptionController.text.isEmpty ? 'No description' : _descriptionController.text,
        duration: int.tryParse(_durationController.text) ?? 30,
        questions: _questions,
        classIds: _selectedClassIds,
      );

      if (quizId != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quiz created successfully!')),
        );

        if (widget.isBottomTab) {
          _resetForm();
          ref.read(teacherTabIndexProvider.notifier).state = 2; // Switch to My Quizzes
        } else {
          Navigator.pop(context);
        }
      }
    }
  }

  void _addQuestionToList() {
    final questionText = _questionTextController.text.trim();
    if (questionText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the question text')),
      );
      return;
    }
    
    final currentType = _selectedType ?? 'multiple_choice';
    
    // Short answer doesn't need a "correct answer" selection in this UI
    if (currentType != 'short_answer' && _selectedCorrectIndices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the correct answer(s)')),
      );
      return;
    }

    // Check if selected options are not empty for MCQs
    if (currentType != 'short_answer' && currentType != 'true_false') {
      for (int index in _selectedCorrectIndices) {
        if (index < 0 || index >= _optionControllers.length) continue;
        if (_optionControllers[index].text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Please fill in Option ${String.fromCharCode(65 + index)}')),
          );
          return;
        }
      }
    }

    final String correctAnswer;
    List<String> options = [];

    if (currentType == 'true_false') {
      options = ['True', 'False'];
      final firstIndex = _selectedCorrectIndices.isNotEmpty ? _selectedCorrectIndices.first : 0;
      correctAnswer = options[firstIndex % options.length];
    } else if (currentType == 'short_answer') {
      options = [];
      correctAnswer = '';
    } else {
      // For multiple_choice and multiple_selection
      options = _optionControllers.map((e) => e.text.trim()).toList();
      
      if (currentType == 'multiple_selection') {
        correctAnswer = _selectedCorrectIndices
            .where((i) => i >= 0 && i < options.length)
            .map((i) => options[i])
            .join(',');
      } else {
        final firstIndex = _selectedCorrectIndices.isNotEmpty ? _selectedCorrectIndices.first : 0;
        if (firstIndex >= 0 && firstIndex < options.length) {
          correctAnswer = options[firstIndex];
        } else {
          correctAnswer = options.isEmpty ? '' : options[0];
        }
      }
    }

    final question = {
      'question_text': questionText,
      'question_type': currentType,
      'points': int.tryParse(_pointsController.text) ?? 1,
      'options': options,
      'correct_answer': correctAnswer,
    };

    final isUpdating = _editingIndex != null;

    setState(() {
      if (isUpdating) {
        _questions[_editingIndex!] = question;
        _editingIndex = null;
      } else {
        _questions.add(question);
      }
      
      _questionTextController.clear();
      _pointsController.text = '1';
      for (var c in _optionControllers) {
        c.clear();
      }
      _selectedCorrectIndices.clear();
      _currentStep = 2; // Go to question list
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isUpdating ? 'Question updated successfully!' : 'Question added successfully!')),
    );
  }

  void _editQuestion(int index) {
    final q = _questions[index];
    setState(() {
      _editingIndex = index;
      _selectedType = q['question_type'];
      _questionTextController.text = q['question_text'] ?? '';
      _pointsController.text = (q['points'] ?? 1).toString();
      
      _selectedCorrectIndices.clear();
      final options = List<String>.from(q['options'] ?? []);
      final String correctAnswer = (q['correct_answer'] ?? '').toString();

      if (_selectedType == 'true_false') {
        if (correctAnswer == 'True') _selectedCorrectIndices.add(0);
        if (correctAnswer == 'False') _selectedCorrectIndices.add(1);
      } else if (_selectedType != 'short_answer') {
        for (int i = 0; i < 4; i++) {
          if (i < options.length) {
            _optionControllers[i].text = options[i];
            
            // Handle multiple selection (comma separated)
            if (_selectedType == 'multiple_selection') {
              final correctParts = correctAnswer.split(',').map((e) => e.trim());
              if (correctParts.contains(options[i])) {
                _selectedCorrectIndices.add(i);
              }
            } else {
              if (options[i] == correctAnswer) {
                _selectedCorrectIndices.add(i);
              }
            }
          } else {
            _optionControllers[i].clear();
          }
        }
      }
      
      _currentStep = 1; // Go to Add Question step
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(teacherProvider);
    final classes = state.classes;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
              child: _buildCurrentStep(state, classes),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStep(TeacherState state, List<dynamic> classes) {
    switch (_currentStep) {
      case 0: return _buildStep0(classes, state.isLoading);
      case 1: return _buildStep1();
      case 2: return _buildStep2(state);
      default: return _buildStep0(classes, state.isLoading);
    }
  }

  Widget _buildStep0(List<dynamic> classes, bool isLoading) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Quiz Title'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _titleController,
            decoration: _buildFormInputDecoration('Enter quiz title...'),
            validator: (v) => v?.isEmpty == true ? 'Title is required' : null,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel('Duration (Mins)'),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: _buildFormInputDecoration('30'),
                      validator: (v) => v?.isEmpty == true ? 'Required' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel('Status'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.edit_note_rounded, color: Color(0xFFF59E0B), size: 18),
                          SizedBox(width: 8),
                          Text('Draft', style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          _buildFieldLabel('Assign to Classes'),
          const SizedBox(height: 12),
          isLoading && classes.isEmpty 
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : _buildClassChips(classes),
          const SizedBox(height: 32),
          _buildFieldLabel('Select Question Type'),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.85,
            children: [
              _buildTypeCard(
                'Multiple Choice',
                'Single correct answer',
                Icons.radio_button_checked_rounded,
                const Color(0xFF6366F1).withValues(alpha: 0.1),
                const Color(0xFF6366F1),
                () => _goToAddQuestion('multiple_choice'),
              ),
              _buildTypeCard(
                'Multiple Select',
                'Multiple correct answers',
                Icons.check_box_rounded,
                const Color(0xFFD946EF).withValues(alpha: 0.1),
                const Color(0xFFD946EF),
                () => _goToAddQuestion('multiple_selection'),
              ),
              _buildTypeCard(
                'True/False',
                'Boolean questions',
                Icons.check_circle_outline_rounded,
                const Color(0xFF10B981).withValues(alpha: 0.1),
                const Color(0xFF10B981),
                () => _goToAddQuestion('true_false'),
              ),
              _buildTypeCard(
                'Short Answer',
                'Text-based answers',
                Icons.description_rounded,
                const Color(0xFFF59E0B).withValues(alpha: 0.1),
                const Color(0xFFF59E0B),
                () => _goToAddQuestion('short_answer'),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  void _goToAddQuestion(String type) {
    if (_formKey.currentState!.validate()) {
      if (_selectedClassIds.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select at least one class')));
        return;
      }
      setState(() {
        _selectedType = type;
        _currentStep = 1;
        _selectedCorrectIndices.clear(); // Clear previous selection
      });
    }
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildFieldLabel('Question Text'),
            Container(
              width: 100,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                   const Icon(Icons.stars_rounded, size: 16, color: Color(0xFF6366F1)),
                   const SizedBox(width: 8),
                   Expanded(
                     child: TextField(
                       controller: _pointsController,
                       keyboardType: TextInputType.number,
                       textAlign: TextAlign.center,
                       style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                       decoration: const InputDecoration(
                         hintText: 'Pts',
                         isDense: true,
                         border: InputBorder.none,
                         contentPadding: EdgeInsets.zero,
                       ),
                     ),
                   ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 120,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: TextField(
            controller: _questionTextController,
            maxLines: null,
            decoration: const InputDecoration(
              hintText: 'Enter your question...',
              hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
              border: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(height: 32),
        if (_selectedType == 'true_false') ...[
          _buildFieldLabel('Correct Answer'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildTFCard('True', 0)),
              const SizedBox(width: 16),
              Expanded(child: _buildTFCard('False', 1)),
            ],
          ),
        ] else if (_selectedType == 'short_answer') ...[
          const SizedBox(height: 32),
        ] else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildFieldLabel('Options'),
              if (_selectedType == 'multiple_selection')
                const Text(
                  'Select all correct answers',
                  style: TextStyle(color: Color(0xFF6366F1), fontSize: 12, fontWeight: FontWeight.w600),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(4, (index) {
            final label = String.fromCharCode(65 + index); // A, B, C, D
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (_selectedType == 'multiple_selection') {
                          if (_selectedCorrectIndices.contains(index)) {
                            _selectedCorrectIndices.remove(index);
                          } else {
                            _selectedCorrectIndices.add(index);
                          }
                        } else {
                          _selectedCorrectIndices.clear();
                          _selectedCorrectIndices.add(index);
                        }
                      });
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _selectedCorrectIndices.contains(index) ? const Color(0xFF6366F1) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          label,
                          style: TextStyle(
                            color: _selectedCorrectIndices.contains(index) ? Colors.white : const Color(0xFF64748B),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF1F5F9)),
                      ),
                      child: TextField(
                        controller: _optionControllers[index],
                        decoration: InputDecoration(
                          hintText: 'Option $label',
                          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 48),
        SizedBox(
          width: double.infinity,
          height: 60,
          child: ElevatedButton(
            onPressed: _addQuestionToList,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E293B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add_circle_outline, size: 20),
                const SizedBox(width: 8),
                Text(_editingIndex != null ? 'Update Question' : 'Add Question', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2(TeacherState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Review Questions',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
        ),
        const SizedBox(height: 16),
        _buildQuestionList(),
        const SizedBox(height: 48),
        SizedBox(
          width: double.infinity,
          height: 60,
          child: OutlinedButton(
            onPressed: () => setState(() => _currentStep = 0),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              foregroundColor: const Color(0xFF6366F1),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_rounded, size: 20),
                SizedBox(width: 8),
                Text('Add More Questions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildSaveButton(state.isLoading),
      ],
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF64748B)));
  }

  Widget _buildTFCard(String label, int index) {
    bool isSelected = _selectedCorrectIndices.contains(index);
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCorrectIndices.clear();
          _selectedCorrectIndices.add(index);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6366F1) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF6366F1) : const Color(0xFFF1F5F9),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF1E293B),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _buildFormInputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5)),
    );
  }


  String _getStepTitle() {
    switch (_currentStep) {
      case 0: return widget.quiz != null ? 'Update Quiz' : 'Quiz Type';
      case 1: return _editingIndex != null ? 'Edit Question' : 'Add Question';
      case 2: return 'Review Quiz';
      default: return 'Create Quiz';
    }
  }

  Widget _buildHeader(BuildContext context) {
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
          colors: [Color(0xFFA855F7), Color(0xFFEC4899)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!widget.isBottomTab)
                GestureDetector(
                  onTap: () {
                    if (_currentStep > 0) {
                      setState(() => _currentStep--);
                    } else {
                      Navigator.pop(context);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                  ),
                )
              else if (_currentStep > 0)
                 GestureDetector(
                  onTap: () => setState(() => _currentStep--),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            _getStepTitle(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.quiz != null 
              ? 'Update your existing quiz for students' 
              : 'Create a new quiz for your students',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: List.generate(3, (index) {
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
                  decoration: BoxDecoration(
                    color: index <= _currentStep ? Colors.white : Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeCard(String title, String subtitle, IconData icon, Color bgColor, Color iconColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey[100]!),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }



  Widget _buildClassChips(List<dynamic> classes) {
    if (classes.isEmpty) return const Text('No classes found. Create one first.', style: TextStyle(color: Colors.red));
    return Wrap(
      spacing: 8,
      children: classes.map((cls) {
        final isSelected = _selectedClassIds.contains(cls.id);
        return FilterChip(
          label: Text(cls.name),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              if (selected) {
                _selectedClassIds.add(cls.id);
              } else {
                _selectedClassIds.remove(cls.id);
              }
            });
          },
          selectedColor: const Color(0xFF1E88E5).withValues(alpha: 0.1),
          checkmarkColor: const Color(0xFF1E88E5),
        );
      }).toList(),
    );
  }

  Widget _buildQuestionList() {
    if (_questions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey[200]!, style: BorderStyle.solid),
        ),
        child: Column(
          children: [
            Icon(Icons.help_outline, color: Colors.grey[400], size: 48),
            const SizedBox(height: 16),
            const Text('No questions added yet', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _questions.length,
      itemBuilder: (context, index) {
        final q = _questions[index];
        final type = q['question_type'] ?? 'multiple_choice';
        
        Color accentColor;
        IconData typeIcon;
        String typeLabel;
        
        switch (type) {
          case 'multiple_selection':
            accentColor = const Color(0xFFD946EF);
            typeIcon = Icons.check_box_rounded;
            typeLabel = 'Multiple Selection';
            break;
          case 'true_false':
            accentColor = const Color(0xFF10B981);
            typeIcon = Icons.check_circle_outline_rounded;
            typeLabel = 'True / False';
            break;
          case 'short_answer':
            accentColor = const Color(0xFFF59E0B);
            typeIcon = Icons.description_rounded;
            typeLabel = 'Short Answer';
            break;
          default:
            accentColor = const Color(0xFF6366F1);
            typeIcon = Icons.radio_button_checked_rounded;
            typeLabel = 'Multiple Choice';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: accentColor.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 8,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [accentColor, accentColor.withValues(alpha: 0.6)],
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(24),
                      bottomLeft: Radius.circular(24),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                             Flexible(
                               child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: accentColor.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(typeIcon, size: 12, color: accentColor),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Q${index + 1} • $typeLabel'.toUpperCase(),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: accentColor,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                             ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFF1F5F9)),
                              ),
                              child: Text(
                                '${q['points']} pts',
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SelectableText(
                          q['question_text'],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                            height: 1.4,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(
                    children: [
                      _buildRoundActionBtn(
                        icon: Icons.edit_rounded,
                        color: const Color(0xFF64748B),
                        bgColor: const Color(0xFFF1F5F9),
                        onPressed: () => _editQuestion(index),
                        tooltip: 'Edit',
                      ),
                      const SizedBox(width: 6),
                      _buildRoundActionBtn(
                        icon: Icons.delete_rounded,
                        color: const Color(0xFFEF4444),
                        bgColor: const Color(0xFFFEF2F2),
                        onPressed: () => setState(() => _questions.removeAt(index)),
                        tooltip: 'Remove',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRoundActionBtn({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.1)),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }

  Widget _buildSaveButton(bool isLoading) {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: isLoading
            ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Text(
                widget.quiz != null ? 'Update Quiz' : 'Publish Quiz',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 1),
              ),
      ),
    );
  }
}


