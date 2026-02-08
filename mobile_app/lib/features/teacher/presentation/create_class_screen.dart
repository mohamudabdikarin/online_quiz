import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';
import 'teacher_provider.dart';

class CreateClassScreen extends ConsumerStatefulWidget {
  const CreateClassScreen({super.key});

  @override
  ConsumerState<CreateClassScreen> createState() => _CreateClassScreenState();
}

class _CreateClassScreenState extends ConsumerState<CreateClassScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sectionController = TextEditingController();
  final _yearController = TextEditingController(text: DateTime.now().year.toString());
  
  List<List<dynamic>>? _csvData;
  String? _fileName;

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result != null) {
        final file = File(result.files.single.path!);
        final bytes = await file.readAsBytes();
        
        // Use a more robust way to handle potentially non-UTF8 files
        String input;
        try {
          input = utf8.decode(bytes);
        } catch (_) {
          // Fallback to latin1 if utf8 fails
          input = latin1.decode(bytes);
        }

        final fields = const CsvToListConverter().convert(input);
        
        if (fields.isEmpty) {
          throw Exception('The selected file appears to be empty.');
        }

        setState(() {
          _csvData = fields;
          _fileName = result.files.single.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error reading CSV: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    final notifier = ref.read(teacherProvider.notifier);
    final classId = await notifier.createClass(
      _nameController.text.trim(),
      _sectionController.text.trim(),
      _yearController.text.trim(),
    );

    if (classId != null) {
      if (_csvData != null) {
        await notifier.uploadRoster(classId, _csvData!);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Class created successfully!')),
        );
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        final error = ref.read(teacherProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error ?? 'Failed to create class'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(teacherProvider).isLoading;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Create New Class'),
        backgroundColor: const Color(0xFFA855F7), // Teacher Purple
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Class Name (e.g. CS101)'),
                validator: (v) => v?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _sectionController,
                decoration: const InputDecoration(labelText: 'Section (e.g. A)'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _yearController,
                decoration: const InputDecoration(labelText: 'Academic Year'),
                keyboardType: TextInputType.number,
                validator: (v) => v?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 32),
              const Text('Student Roster (Optional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              const Text('Upload a CSV file with student IDs and Names.', style: TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickFile,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[200]!, style: BorderStyle.solid),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.upload_file, color: _fileName != null ? Colors.green : const Color(0xFFA855F7)),
                      const SizedBox(width: 8),
                      Text(_fileName ?? 'Select CSV File', style: TextStyle(color: _fileName != null ? Colors.green : const Color(0xFFA855F7), fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              if (_csvData != null) ...[
                const SizedBox(height: 8),
                Text('Found ${_csvData!.length - 1} students in file', style: const TextStyle(color: Colors.green, fontSize: 12)),
              ],
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA855F7),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Create Class'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
