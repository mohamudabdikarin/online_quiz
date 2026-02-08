class User {
  final dynamic id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? gender;
  final String status;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.gender,
    this.status = 'Active',
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? json['_id'],
      name: json['name'] ?? '${json['first_name'] ?? ''} ${json['last_name'] ?? ''}'.trim(),
      email: json['email'] ?? '',
      role: json['role'] ?? json['user_type'] ?? 'student',
      phone: json['phone'],
      gender: json['gender'],
      status: json['status'] ?? 'Active',
    );
  }
}
