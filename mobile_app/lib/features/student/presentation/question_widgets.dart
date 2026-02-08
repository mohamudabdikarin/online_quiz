import 'package:flutter/material.dart';
import 'dart:convert';

class RadioGroup<T> extends StatelessWidget {
  final T groupValue;
  final ValueChanged<T?> onChanged;
  final Widget child;

  const RadioGroup({
    super.key,
    required this.groupValue,
    required this.onChanged,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return _RadioGroupInfo(
      groupValue: groupValue,
      onChanged: (value) => onChanged(value as T?),
      child: child,
    );
  }
}

class _RadioGroupInfo extends InheritedWidget {
  final dynamic groupValue;
  final ValueChanged<dynamic> onChanged;

  const _RadioGroupInfo({
    required this.groupValue,
    required this.onChanged,
    required super.child,
  });

  static _RadioGroupInfo? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_RadioGroupInfo>();
  }

  @override
  bool updateShouldNotify(_RadioGroupInfo oldWidget) =>
      groupValue != oldWidget.groupValue || onChanged != oldWidget.onChanged;
}

class RadioListTile<T> extends StatelessWidget {
  final Widget title;
  final T value;
  final Color? activeColor;

  const RadioListTile({
    super.key,
    required this.title,
    required this.value,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final info = _RadioGroupInfo.of(context);

    return InkWell(
      onTap: () => info?.onChanged(value),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Row(
          children: [
            Radio<T>(
              value: value,
              // ignore: deprecated_member_use
              groupValue: info?.groupValue as T?,
              // ignore: deprecated_member_use
              onChanged: (T? val) => info?.onChanged(val),
              activeColor: activeColor,
            ),
            const SizedBox(width: 8),
            Expanded(child: title),
          ],
        ),
      ),
    );
  }
}

class MultipleChoiceWidget extends StatefulWidget {
  final Map<String, dynamic> question;
  final Function(String) onAnswerChanged;
  final String? initialAnswer;

  const MultipleChoiceWidget({
    super.key,
    required this.question,
    required this.onAnswerChanged,
    this.initialAnswer,
  });

  @override
  State<MultipleChoiceWidget> createState() => _MultipleChoiceWidgetState();
}

class _MultipleChoiceWidgetState extends State<MultipleChoiceWidget> {
  Set<int> _selectedIndices = {};
  List<String> _processedOptions = [];

  @override
  void initState() {
    super.initState();
    _initializeOptionsAndSelection();
  }

  void _initializeOptionsAndSelection() {
    final question = widget.question;
    final optionsRaw = question['options'] ?? question['choices'] ?? question['question_options'] ?? question['answer_options'];
    
    _processedOptions = [];
    if (optionsRaw is List) {
      _processedOptions = optionsRaw.map((e) => e.toString().trim()).toList();
    } else if (optionsRaw is String) {
      if (optionsRaw.startsWith('[') && optionsRaw.endsWith(']')) {
        try {
          _processedOptions = (json.decode(optionsRaw) as List).map((e) => e.toString().trim()).toList();
        } catch (_) {
          _processedOptions = optionsRaw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        }
      } else {
        _processedOptions = optionsRaw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
    }

    if (widget.initialAnswer != null && widget.initialAnswer!.isNotEmpty) {
      final initialParts = widget.initialAnswer!.split(',').map((e) => e.trim()).toList();
      final List<String> remainingParts = List.from(initialParts);
      
      _selectedIndices = {};
      for (int i = 0; i < _processedOptions.length; i++) {
        if (remainingParts.contains(_processedOptions[i])) {
          _selectedIndices.add(i);
          remainingParts.remove(_processedOptions[i]);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final rawType = (
      question['question_type'] ?? 
      question['questionType'] ?? 
      question['type'] ?? 
      ''
    ).toString().toLowerCase();

    // Flexible Multiple Selection Check
    if (rawType.contains('selection') || 
        (rawType.contains('select') && !rawType.contains('choice')) || 
        rawType.contains('checkbox') || 
        rawType == '4') {
      return _buildMultipleSelection();
    }
    
    return _buildSingleChoice();
  }

  void _notifyChange() {
    final selectedTexts = _selectedIndices.map((i) => _processedOptions[i]).toList();
    widget.onAnswerChanged(selectedTexts.join(','));
  }

  Widget _buildSingleChoice() {
    final selectedIndex = _selectedIndices.isNotEmpty ? _selectedIndices.first : -1;
    return RadioGroup<int>(
      groupValue: selectedIndex,
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _selectedIndices = {value};
          });
          _notifyChange();
        }
      },
      child: Column(
        children: _processedOptions.asMap().entries.map((entry) {
          final index = entry.key;
          final optText = entry.value;
          return RadioListTile<int>(
            title: Text(optText),
            value: index,
            activeColor: Theme.of(context).primaryColor,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMultipleSelection() {
    return Column(
      children: _processedOptions.asMap().entries.map((entry) {
        final index = entry.key;
        final optText = entry.value;
        final isSelected = _selectedIndices.contains(index);
        
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: InkWell(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedIndices.remove(index);
                } else {
                  _selectedIndices.add(index);
                }
              });
              _notifyChange();
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: Row(
                children: [
                  Checkbox(
                    value: isSelected,
                    onChanged: (bool? value) {
                      setState(() {
                        if (value == true) {
                          _selectedIndices.add(index);
                        } else {
                          _selectedIndices.remove(index);
                        }
                      });
                      _notifyChange();
                    },
                    activeColor: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(optText)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class TrueFalseWidget extends StatelessWidget {
  final Function(String) onAnswerChanged;
  final String? initialAnswer;

  const TrueFalseWidget({
    super.key,
    required this.onAnswerChanged,
    this.initialAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return RadioGroup<String>(
      groupValue: initialAnswer ?? '',
      onChanged: (value) => value != null ? onAnswerChanged(value) : null,
      child: Column(
        children: [
          RadioListTile<String>(
            title: const Text('True'),
            value: 'True',
            activeColor: Theme.of(context).primaryColor,
          ),
          RadioListTile<String>(
            title: const Text('False'),
            value: 'False',
            activeColor: Theme.of(context).primaryColor,
          ),
        ],
      ),
    );
  }
}

class ShortAnswerWidget extends StatelessWidget {
  final Function(String) onAnswerChanged;
  final String? initialAnswer;

  const ShortAnswerWidget({
    super.key,
    required this.onAnswerChanged,
    this.initialAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      decoration: const InputDecoration(
        hintText: 'Type your answer here...',
      ),
      maxLines: 3,
      onChanged: onAnswerChanged,
      controller: TextEditingController(text: initialAnswer)..selection = TextSelection.collapsed(offset: initialAnswer?.length ?? 0),
    );
  }
}
