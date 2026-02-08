class Quiz {
  final dynamic id;
  final String title;
  final String description;
  final String status;
  final String? roomCode;
  final int durationMinutes;
  final String? startTime;

  final Map<String, dynamic>? additionalData;

  Quiz({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    this.roomCode,
    required this.durationMinutes,
    this.startTime,
    this.additionalData,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) {
    return Quiz(
      id: json['id'] ?? json['_id'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      status: json['status'] ?? 'inactive',
      roomCode: json['room_code'],
      durationMinutes: json['duration_minutes'] ?? 30,
      startTime: json['start_time'],
      additionalData: json, // Store full json for extra stats
    );
  }
}
