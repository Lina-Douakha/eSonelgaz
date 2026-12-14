import 'package:cloud_firestore/cloud_firestore.dart';









class Complaint {
  
  
  static const int delaiModificationHeures = 48;

  final String id;
  final String userId;
  final String category;
  final String description;
  final String status; 
  final List<String> attachments;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? assignedTo;
  final String? lastComment;
  final double? progressPercentage;

  
  
  final String? rejectionReason;

  
  
  final bool isDeleted;

  
  final DateTime? deletedAt;

  Complaint({
    required this.id,
    required this.userId,
    required this.category,
    required this.description,
    required this.status,
    this.attachments = const [],
    required this.createdAt,
    this.updatedAt,
    this.assignedTo,
    this.lastComment,
    this.progressPercentage = 0,
    this.rejectionReason,
    this.isDeleted = false,
    this.deletedAt,
  });

  
  factory Complaint.fromMap(Map<String, dynamic> data) {
    try {
      return Complaint(
        id: (data['id'] ?? 'N/A').toString(),
        userId: (data['userId'] ?? 'N/A').toString(),
        category: (data['category'] ?? 'N/A').toString(),
        description: (data['description'] ?? 'N/A').toString(),
        status: (data['status'] ?? 'Attente').toString(),
        attachments: data['attachments'] is List
            ? List<String>.from(
                (data['attachments'] as List).map((x) => x.toString()))
            : [],
        createdAt: _parseDate(data['createdAt']) ?? DateTime.now(),
        updatedAt: _parseDate(data['updatedAt']),
        assignedTo:
            data['assignedTo'] != null ? data['assignedTo'].toString() : null,
        lastComment:
            data['lastComment'] != null ? data['lastComment'].toString() : null,
        progressPercentage: data['progressPercentage'] != null
            ? (data['progressPercentage'] as num).toDouble()
            : 0,
        
        rejectionReason: data['rejectionReason'] != null
            ? data['rejectionReason'].toString()
            : null,
        
        
        
        isDeleted: data['isDeleted'] == true,
        deletedAt: _parseDate(data['deletedAt']),
      );
    } catch (e) {
      print('Erreur parsing Complaint: $e');
      print('Data: $data');
      rethrow;
    }
  }

  
  
  
  
  
  
  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  
  
  
  
  
  
  
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'category': category,
      'description': description,
      'status': status,
      'attachments': attachments,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'assignedTo': assignedTo,
      'lastComment': lastComment,
      'progressPercentage': progressPercentage ?? 0,
      'rejectionReason': rejectionReason,
      'isDeleted': isDeleted,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
    };
  }

  @override
  String toString() {
    return 'Complaint(id: $id, category: $category, status: $status, userId: $userId)';
  }

  
  Complaint copyWith({
    String? id,
    String? userId,
    String? category,
    String? description,
    String? status,
    List<String>? attachments,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? assignedTo,
    String? lastComment,
    double? progressPercentage,
    String? rejectionReason,
    bool? isDeleted,
    DateTime? deletedAt,
  }) {
    return Complaint(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      category: category ?? this.category,
      description: description ?? this.description,
      status: status ?? this.status,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      assignedTo: assignedTo ?? this.assignedTo,
      lastComment: lastComment ?? this.lastComment,
      progressPercentage: progressPercentage ?? this.progressPercentage,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  
  bool get isPending => status == 'Attente';
  bool get isInProgress => status == 'En Cours';
  bool get isResolved => status == 'Résolue';
  bool get isRejected => status == 'Rejetée';

  bool get isCompleted => isResolved || isRejected;
  bool get isActive => isPending || isInProgress;

  String get displayStatus => status;
  String get displayDate => createdAt.toString().split(' ')[0];
  int get progressInt => (progressPercentage ?? 0).toInt();

  

  
  Duration get ageDepuisCreation => DateTime.now().difference(createdAt);

  
  bool get delaiDepasse =>
      ageDepuisCreation.inHours >= delaiModificationHeures;

  
  
  Duration get tempsRestantModification {
    final restant =
        const Duration(hours: delaiModificationHeures) - ageDepuisCreation;
    return restant.isNegative ? Duration.zero : restant;
  }

  
  int get heuresRestantes => tempsRestantModification.inHours;

  
  int get minutesRestantes => tempsRestantModification.inMinutes % 60;

  
  
  
  
  
  
  
  
  
  
  bool get canBeModified => !isDeleted && isPending && !delaiDepasse;

  
  
  String? get raisonBlocageModification {
    if (isDeleted) return 'edit_blocked_deleted';
    if (!isPending) return 'edit_blocked_in_treatment';
    if (delaiDepasse) return 'edit_blocked_delay_expired';
    return null;
  }

  String? get priority => null;
}