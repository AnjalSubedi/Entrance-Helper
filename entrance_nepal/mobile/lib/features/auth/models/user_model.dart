class UserModel {
  final String id;
  final String email;
  final String name;
  final String targetExam;
  final bool isVerified;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.targetExam,
    this.isVerified = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      targetExam: json['targetExam'] as String,
      isVerified: json['isVerified'] ?? true, // If coming from log-in, verified is already true
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'targetExam': targetExam,
      'isVerified': isVerified,
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? targetExam,
    bool? isVerified,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      targetExam: targetExam ?? this.targetExam,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
