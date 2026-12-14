import 'package:cloud_firestore/cloud_firestore.dart';







class AppUser {
  final String userId;
  final String name;
  final String email;
  final String? phone;
  final String? address;
  final String role; 
  final String? signupMethod; 
  final String? profilePicture;
  final bool isBlocked;
  final bool isVerified;
  final bool emailVerified;
  final bool isDeleted;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastLogin;
  final DateTime? verifiedAt;

  const AppUser({
    required this.userId,
    required this.name,
    required this.email,
    this.phone,
    this.address,
    required this.role,
    this.signupMethod,
    this.profilePicture,
    this.isBlocked = false,
    this.isVerified = false,
    this.emailVerified = false,
    this.isDeleted = false,
    this.createdAt,
    this.updatedAt,
    this.lastLogin,
    this.verifiedAt,
  });

  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return AppUser(
      userId: (data['userId'] as String?) ?? doc.id,
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      phone: data['phone'] as String?,
      address: data['address'] as String?,
      role: (data['role'] as String?) ?? 'client',
      signupMethod: data['signupMethod'] as String?,
      profilePicture: data['profilePicture'] as String?,
      isBlocked: (data['isBlocked'] as bool?) ?? false,
      isVerified: (data['isVerified'] as bool?) ?? false,
      emailVerified: (data['emailVerified'] as bool?) ?? false,
      isDeleted: (data['isDeleted'] as bool?) ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      lastLogin: (data['lastLogin'] as Timestamp?)?.toDate(),
      verifiedAt: (data['verifiedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get displayCreatedAt => _format(createdAt);
  String get displayLastLogin => _format(lastLogin);
  String get displayVerifiedAt => _format(verifiedAt);

  static String _format(DateTime? d) {
    if (d == null) return '-';
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year} à '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }
}