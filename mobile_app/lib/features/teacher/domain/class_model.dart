class ClassModel {
  final dynamic id;
  final String name;
  final String section;
  final String academicYear;
  final int studentCount;

  ClassModel({
    required this.id,
    required this.name,
    required this.section,
    required this.academicYear,
    this.studentCount = 0,
  });

  factory ClassModel.fromJson(Map<String, dynamic> json) {
    return ClassModel(
      id: json['id'] ?? json['_id'],
      name: json['name'] ?? '',
      section: json['section'] ?? '',
      academicYear: json['academic_year'] ?? '',
      studentCount: json['student_count'] ?? 0,
    );
  }
}
