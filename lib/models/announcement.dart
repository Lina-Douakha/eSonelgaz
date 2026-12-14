import 'package:cloud_firestore/cloud_firestore.dart';



class Announcement {
  final String id;
  final String title;
  final String content;
  final String category;
  final String status;
  final DateTime createdAt;
  final DateTime? publishedAt;
  final DateTime? expiryDate;
  final bool isDeleted;
  final String createdBy;
  
  
  bool userRead = false;

  Announcement({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    required this.status,
    required this.createdAt,
    this.publishedAt,
    this.expiryDate,
    this.isDeleted = false,
    required this.createdBy,
  });

  String get displayDate {
    final d = createdAt;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  String? get displayExpiryDate {
    final d = expiryDate;
    if (d == null) return null;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  factory Announcement.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Announcement(
      id: doc.id,
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      category: data['category'] ?? 'Information',
      status: data['status'] ?? 'Brouillon',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      publishedAt: (data['publishedAt'] as Timestamp?)?.toDate(),
      expiryDate: (data['expiryDate'] as Timestamp?)?.toDate(),
      isDeleted: data['isDeleted'] ?? false,
      createdBy: data['createdBy'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'category': category,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'publishedAt': publishedAt != null ? Timestamp.fromDate(publishedAt!) : null,
      'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
      'isDeleted': isDeleted,
      'createdBy': createdBy,
    };
  }
}