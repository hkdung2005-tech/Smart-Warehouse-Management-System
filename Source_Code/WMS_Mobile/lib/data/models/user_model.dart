class UserModel {
  final int userId;
  final String username;
  final String fullName;
  final String role;

  UserModel({required this.userId, required this.username, required this.fullName, required this.role});

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      userId: json['userId'] ?? 0,
      username: json['username'] ?? '',
      fullName: json['fullName'] ?? '',
      role: json['role'] ?? '',
    );
  }
}