class UserModel {
  // User information
  final String uid;
  final String name;
  final String email;
  final String department;
  final String level;
  final String photoUrl;

  // Constructor
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.department,
    required this.level,
    this.photoUrl = '',
  });

  // Convert UserModel to Firestore data
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'department': department,
      'level': level,
      'photoUrl': photoUrl,
    };
  }

  // Convert Firestore data to UserModel
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      department: map['department'] ?? '',
      level: map['level'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
    );
  }
}