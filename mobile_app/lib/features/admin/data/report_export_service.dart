import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/file_saver.dart';

class ReportExportService {
  static Future<void> exportToCsv({
    required String fileName,
    required List<List<dynamic>> rows,
  }) async {
    String csvData = const ListToCsvConverter().convert(rows);
    List<int> encoded = utf8.encode(csvData);
    
    // Add UTF-8 BOM so Excel opens it with correct encoding
    Uint8List bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...encoded]);
    
    await FileSaver.instance.saveFile(
      fileName: '$fileName.csv',
      bytes: bytes,
      mimeType: 'text/csv',
    );
  }

  static Future<void> exportStudentPerformance(List<dynamic> data) async {
    List<List<dynamic>> rows = [
      ['Student ID', 'Name', 'Email', 'Avg Score (%)', 'Quizzes Completed', 'Highest Score (%)']
    ];

    for (var item in data) {
      rows.add([
        item['student_id'] ?? '',
        item['name'] ?? '',
        item['email'] ?? '',
        item['avg_score'] ?? 0,
        item['quizzes'] ?? 0,
        item['highest_score'] ?? 0,
      ]);
    }

    final date = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await exportToCsv(
      fileName: 'Student_Performance_$date',
      rows: rows,
    );
  }

  static Future<void> exportQuizMetrics(List<dynamic> data) async {
    List<List<dynamic>> rows = [
      ['Quiz Title', 'Room Code', 'Avg Score (%)', 'Total Submissions', 'Highest Score (%)']
    ];

    for (var item in data) {
      rows.add([
        item['title'] ?? '',
        item['room_code'] ?? '',
        item['avg_score'] ?? 0,
        item['attempts'] ?? 0,
        item['highest_score'] ?? 0,
      ]);
    }

    final date = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await exportToCsv(
       fileName: 'Quiz_Metrics_$date',
       rows: rows,
    );
  }

  static Future<void> exportSubjectInsights(List<dynamic> data) async {
     List<List<dynamic>> rows = [
      ['Subject Name', 'Avg Score (%)']
    ];

    for (var item in data) {
      rows.add([
        item['label'] ?? '',
        item['value'] ?? 0,
      ]);
    }

    final date = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await exportToCsv(
       fileName: 'Teaching_Insights_$date',
       rows: rows,
    );
  }
}
