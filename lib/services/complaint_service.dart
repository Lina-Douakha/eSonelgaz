import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:easy_localization/easy_localization.dart';
import '../models/complaint.dart';
import '../../models/audit_log.dart';
import 'audit_service.dart';

class ComplaintService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AuditService _auditService = AuditService();

  
  
  
  
  static const Map<String, double> _defaultProgressByStatus = {
    'Attente': 0,
    'En Cours': 50,
    'Résolue': 100,
    'Rejetée': -1,
  };

  
  
  
  
  
  
  
  
  
  
  
  
  Future<DocumentSnapshot<Map<String, dynamic>>?> _findDocByField(
      String complaintId) async {
    final snapshot = await _firestore
        .collection('reclamations')
        .where('id', isEqualTo: complaintId)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      print('Aucun document trouvé avec id: $complaintId');
      return null;
    }
    return snapshot.docs.first;
  }

  
  
  Future<void> _logAudit({
    required String complaintId,
    required String action,
    required String userRole,
    Map<String, dynamic>? oldValue,
    Map<String, dynamic>? newValue,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      await _firestore.collection('auditLog').add({
        'reclamationId': complaintId,
        'action': action,
        'userId': userId,
        'userRole': userRole,
        'timestamp': FieldValue.serverTimestamp(),
        if (oldValue != null) 'oldValue': oldValue,
        if (newValue != null) 'newValue': newValue,
      });
    } catch (e) {
      print('Erreur _logAudit: $e');
    }
  }

  
  Future<Map<String, dynamic>> createComplaint({
    required String category,
    required String description,
    required List<String> attachments,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        return {
          'success': false,
          'message': 'complaint_user_not_authenticated'.tr(),
        };
      }

      final docRef = _firestore.collection('reclamations').doc();
      final complaintId = 'REC-${docRef.id.substring(0, 6).toUpperCase()}';

      final complaint = Complaint(
        id: complaintId,
        userId: userId,
        category: category,
        description: description,
        status: 'Attente',
        attachments: attachments,
        createdAt: DateTime.now(),
        progressPercentage: 0,
        isDeleted: false,
      );

      await docRef.set({
        ...complaint.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      
      await _logAudit(
        complaintId: complaintId,
        action: 'created',
        userRole: 'client',
        newValue: {'status': 'Attente', 'category': category},
      );

      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.complaint,
        entityId: complaintId,
        entityName: '$category complaint',
        changes: {
          'category': category,
          'description': description,
          'attachmentCount': attachments.length,
          'status': 'Attente',
        },
        reason: 'Client création réclamation',
      );

      return {
        'success': true,
        'message': 'complaint_created_success'.tr(),
        'complaintId': complaintId,
      };
    } catch (e) {
      print('Erreur createComplaint: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.complaint,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: 'Complaint',
        isSuccessful: false,
        errorMessage: e.toString(),
      );

      return {
        'success': false,
        'message': 'complaint_create_error'.tr(args: [e.toString()]),
      };
    }
  }

  
  
  
  Future<Map<String, dynamic>> updateComplaintByClient({
    required String complaintId,
    required String category,
    required String description,
    required List<String> attachments,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        return {
          'success': false,
          'message': 'complaint_user_not_authenticated'.tr(),
        };
      }

      final doc = await _findDocByField(complaintId);
      if (doc == null) {
        return {'success': false, 'message': 'complaint_not_found'.tr()};
      }

      final complaint = Complaint.fromMap(doc.data()!);

      if (complaint.userId != userId) {
        return {'success': false, 'message': 'complaint_not_owner'.tr()};
      }

      if (!complaint.canBeModified) {
        return {
          'success': false,
          'message': (complaint.raisonBlocageModification ?? 'error_generic').tr(),
        };
      }

      await doc.reference.update({
        'category': category,
        'description': description,
        'attachments': attachments,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      
      await _logAudit(
        complaintId: complaintId,
        action: 'updated_by_client',
        userRole: 'client',
        oldValue: {
          'category': complaint.category,
          'description': complaint.description,
        },
        newValue: {
          'category': category,
          'description': description,
        },
      );

      
      final changes = <String, dynamic>{};
      if (complaint.category != category) {
        changes['category'] = {
          'before': complaint.category,
          'after': category,
        };
      }
      if (complaint.description != description) {
        changes['description'] = {
          'before': complaint.description,
          'after': description,
        };
      }
      if (complaint.attachments.length != attachments.length) {
        changes['attachmentCount'] = {
          'before': complaint.attachments.length,
          'after': attachments.length,
        };
      }

      if (changes.isNotEmpty) {
        await _auditService.logAction(
          actionType: AuditActionType.update,
          entityType: AuditEntityType.complaint,
          entityId: complaintId,
          entityName: 'Complaint $complaintId',
          changes: changes,
          reason: 'Client modification réclamation',
        );
      }

      return {'success': true, 'message': 'complaint_updated_success'.tr()};
    } catch (e) {
      print('Erreur updateComplaintByClient: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.update,
        entityType: AuditEntityType.complaint,
        entityId: complaintId,
        entityName: 'Complaint $complaintId',
        isSuccessful: false,
        errorMessage: e.toString(),
      );

      return {
        'success': false,
        'message': 'complaint_update_error'.tr(args: [e.toString()]),
      };
    }
  }

  
  
  Future<Map<String, dynamic>> softDeleteComplaintByClient(
      String complaintId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        return {
          'success': false,
          'message': 'complaint_user_not_authenticated'.tr(),
        };
      }

      final doc = await _findDocByField(complaintId);
      if (doc == null) {
        return {'success': false, 'message': 'complaint_not_found'.tr()};
      }

      final complaint = Complaint.fromMap(doc.data()!);

      if (complaint.userId != userId) {
        return {'success': false, 'message': 'complaint_not_owner'.tr()};
      }

      if (!complaint.canBeModified) {
        return {
          'success': false,
          'message': (complaint.raisonBlocageModification ?? 'error_generic').tr(),
        };
      }

      await doc.reference.update({
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      
      await _logAudit(
        complaintId: complaintId,
        action: 'deleted_by_client',
        userRole: 'client',
        oldValue: {'isDeleted': false},
        newValue: {'isDeleted': true},
      );

      
      await _auditService.logAction(
        actionType: AuditActionType.softDelete,
        entityType: AuditEntityType.complaint,
        entityId: complaintId,
        entityName: 'Complaint $complaintId',
        changes: {
          'isDeleted': {
            'before': false,
            'after': true,
          },
        },
        reason: 'Client suppression (soft delete) réclamation',
      );

      return {'success': true, 'message': 'complaint_deleted_success'.tr()};
    } catch (e) {
      print('Erreur softDeleteComplaintByClient: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.softDelete,
        entityType: AuditEntityType.complaint,
        entityId: complaintId,
        entityName: 'Complaint $complaintId',
        isSuccessful: false,
        errorMessage: e.toString(),
      );

      return {
        'success': false,
        'message': 'complaint_delete_error'.tr(args: [e.toString()]),
      };
    }
  }

  
  Future<List<Complaint>> getUserComplaints() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('userId null');
        return [];
      }

      final snapshot = await _firestore
          .collection('reclamations')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      final complaints = snapshot.docs
          .map((doc) {
            try {
              return Complaint.fromMap(doc.data());
            } catch (e) {
              print('Erreur parsing document: $e');
              return null;
            }
          })
          .whereType<Complaint>()
          .where((c) => !c.isDeleted)
          .toList();

      return complaints;
    } catch (e) {
      print('Erreur getUserComplaints: $e');
      return [];
    }
  }

  
  Stream<List<Complaint>> getUserComplaintsStream() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      print('userId null pour stream');
      return Stream.value([]);
    }

    return _firestore
        .collection('reclamations')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) {
            try {
              return Complaint.fromMap(doc.data());
            } catch (e) {
              print('Erreur parsing stream document: $e');
              return null;
            }
          })
          .whereType<Complaint>()
          .where((c) => !c.isDeleted)
          .toList();

      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  
  Stream<List<Complaint>> getAllComplaintsStream({bool includeDeleted = false}) {
    return _firestore
        .collection('reclamations')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) {
            try {
              return Complaint.fromMap(doc.data());
            } catch (e) {
              print('Erreur parsing admin document: $e');
              return null;
            }
          })
          .whereType<Complaint>()
          .toList();

      if (includeDeleted) return list;
      return list.where((c) => !c.isDeleted).toList();
    });
  }

  
  Future<Complaint?> getComplaintDetails(String complaintId) async {
    try {
      final doc = await _findDocByField(complaintId);
      if (doc == null) return null;
      return Complaint.fromMap(doc.data()!);
    } catch (e) {
      print('Erreur getComplaintDetails: $e');
      return null;
    }
  }

  
  Future<void> seedCategories() async {
    try {
      final snapshot = await _firestore
          .collection('categories')
          .get();

      if (snapshot.docs.isNotEmpty) {
        print('Les catégories existent déjà, on ignore le seed');
        return;
      }

      final categories = [
        {
          'name': 'Facturation',
          'icon': 'receipt',
          'order': 1,
          'active': true,
        },
        {
          'name': 'Coupure de courant',
          'icon': 'power_off',
          'order': 2,
          'active': true,
        },
        {
          'name': 'Tiers payant',
          'icon': 'account_balance',
          'order': 3,
          'active': true,
        },
        {
          'name': 'Qualité du service',
          'icon': 'signal_cellular_alt',
          'order': 4,
          'active': true,
        },
        {
          'name': 'Autre',
          'icon': 'help_outline',
          'order': 5,
          'active': true,
        },
      ];

      final batch = _firestore.batch();
      for (final category in categories) {
        final docRef = _firestore.collection('categories').doc();
        batch.set(docRef, category);
      }
      await batch.commit();

      print('Categories semées avec succès');
    } catch (e) {
      print('Erreur seedCategories: $e');
    }
  }

  
  Future<List<String>> getCategories() async {
    try {
      final snapshot = await _firestore
          .collection('categories')
          .get();

      if (snapshot.docs.isEmpty) {
        print('Aucune catégorie trouvée! Utilisation fallback.');
        return _defaultCategories();
      }

      final docs = snapshot.docs.toList();
      docs.sort((a, b) {
        final orderA = a.data()['order'] as int? ?? 999;
        final orderB = b.data()['order'] as int? ?? 999;
        return orderA.compareTo(orderB);
      });

      final categories = docs
          .where((doc) => doc.data()['active'] == true)
          .map((doc) => doc.data()['name'] as String)
          .toList();

      print('Catégories chargées: ${categories.length}');
      return categories;
    } catch (e) {
      print('Erreur getCategories: $e');
      return _defaultCategories();
    }
  }

  
  List<String> _defaultCategories() {
    return [
      'Facturation',
      'Coupure de courant',
      'Tiers payant',
      'Qualité du service',
      'Autre',
    ];
  }

  
  Future<Map<String, int>> getUserStats() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return {};

      final snapshot = await _firestore
          .collection('reclamations')
          .where('userId', isEqualTo: userId)
          .get();

      final docs = snapshot.docs
          .where((doc) => doc.data()['isDeleted'] != true)
          .toList();

      return {
        'total': docs.length,
        'pending': docs.where((d) => d.data()['status'] == 'Attente').length,
        'inProgress': docs.where((d) => d.data()['status'] == 'En Cours').length,
        'resolved': docs.where((d) => d.data()['status'] == 'Résolue').length,
      };
    } catch (e) {
      print('Erreur getUserStats: $e');
      return {};
    }
  }

  
  Future<List<Map<String, dynamic>>> getComplaintHistory(
      String complaintId) async {
    try {
      final snapshot = await _firestore
          .collection('auditLog')
          .where('reclamationId', isEqualTo: complaintId)
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      print('Erreur getComplaintHistory (index manquant ?): $e');

      try {
        final snapshot = await _firestore
            .collection('auditLog')
            .where('reclamationId', isEqualTo: complaintId)
            .get();

        final list = snapshot.docs.map((doc) => doc.data()).toList();
        list.sort((a, b) {
          final ta = a['timestamp'];
          final tb = b['timestamp'];
          if (ta is Timestamp && tb is Timestamp) return tb.compareTo(ta);
          return 0;
        });
        return list;
      } catch (e2) {
        print('Erreur getComplaintHistory (repli): $e2');
        return [];
      }
    }
  }

  
  Future<bool> updateComplaintStatus({
    required String complaintId,
    required String newStatus,
    String? rejectionReason,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final doc = await _findDocByField(complaintId);
      if (doc == null) return false;

      final ancienStatut = doc.data()?['status'];
      final newProgress = _defaultProgressByStatus[newStatus] ?? 0;

      await doc.reference.update({
        'status': newStatus,
        'progressPercentage': newProgress,
        'updatedAt': FieldValue.serverTimestamp(),
        'rejectionReason': newStatus == 'Rejetée' ? rejectionReason : null,
      });

      
      await _logAudit(
        complaintId: complaintId,
        action: 'status_changed',
        userRole: 'admin',
        oldValue: {'status': ancienStatut},
        newValue: {
          'status': newStatus,
          'progressPercentage': newProgress,
          if (newStatus == 'Rejetée' && rejectionReason != null)
            'rejectionReason': rejectionReason,
        },
      );

      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.complaint,
        entityId: complaintId,
        entityName: 'Complaint $complaintId',
        changes: {
          'status': {
            'before': ancienStatut,
            'after': newStatus,
          },
          'progressPercentage': {
            'before': doc.data()?['progressPercentage'] ?? 0,
            'after': newProgress,
          },
          if (newStatus == 'Rejetée' && rejectionReason != null)
            'rejectionReason': rejectionReason,
        },
        reason: 'Admin changement statut: $ancienStatut → $newStatus',
      );

      return true;
    } catch (e) {
      print('Erreur updateComplaintStatus: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.complaint,
        entityId: complaintId,
        entityName: 'Complaint $complaintId',
        isSuccessful: false,
        errorMessage: e.toString(),
      );

      return false;
    }
  }

  
  Future<bool> updateComplaintProgress({
    required String complaintId,
    required double progressPercentage,
  }) async {
    try {
      final clampedProgress = progressPercentage.clamp(1, 99);

      final doc = await _findDocByField(complaintId);
      if (doc == null) return false;

      final currentStatus = doc.data()?['status'];

      if (currentStatus != 'En Cours') {
        print(
            'Progression manuelle ignorée: le statut doit être "En Cours" (actuel: $currentStatus)');
        return false;
      }

      final oldProgress = doc.data()?['progressPercentage'] ?? 0;

      await doc.reference.update({
        'progressPercentage': clampedProgress,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      
      if (oldProgress != clampedProgress) {
        await _auditService.logAction(
          actionType: AuditActionType.update,
          entityType: AuditEntityType.complaint,
          entityId: complaintId,
          entityName: 'Complaint $complaintId',
          changes: {
            'progressPercentage': {
              'before': oldProgress,
              'after': clampedProgress,
            },
          },
          reason: 'Admin ajustement progression',
        );
      }

      return true;
    } catch (e) {
      print('Erreur updateComplaintProgress: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.update,
        entityType: AuditEntityType.complaint,
        entityId: complaintId,
        entityName: 'Complaint $complaintId',
        isSuccessful: false,
        errorMessage: e.toString(),
      );

      return false;
    }
  }

  
  
  Future<bool> deleteComplaint(String complaintId) async {
    try {
      final doc = await _findDocByField(complaintId);
      if (doc == null) return false;

      await doc.reference.update({
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      
      await _logAudit(
        complaintId: complaintId,
        action: 'deleted_by_admin',
        userRole: 'admin',
        newValue: {'isDeleted': true},
      );

      
      await _auditService.logAction(
        actionType: AuditActionType.softDelete,
        entityType: AuditEntityType.complaint,
        entityId: complaintId,
        entityName: 'Complaint $complaintId',
        changes: {
          'isDeleted': {
            'before': false,
            'after': true,
          },
        },
        reason: 'Admin suppression (soft delete) réclamation',
      );

      return true;
    } catch (e) {
      print('Erreur deleteComplaint: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.softDelete,
        entityType: AuditEntityType.complaint,
        entityId: complaintId,
        entityName: 'Complaint $complaintId',
        isSuccessful: false,
        errorMessage: e.toString(),
      );

      return false;
    }
  }

  
  Future<List<Complaint>> searchComplaints(String query) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return [];

      final snapshot = await _firestore
          .collection('reclamations')
          .where('userId', isEqualTo: userId)
          .get();

      final complaints = snapshot.docs
          .map((doc) => Complaint.fromMap(doc.data()))
          .where((c) => !c.isDeleted)
          .toList();

      return complaints
          .where((complaint) =>
              complaint.id.toLowerCase().contains(query.toLowerCase()) ||
              complaint.description.toLowerCase().contains(query.toLowerCase()) ||
              complaint.category.toLowerCase().contains(query.toLowerCase()))
          .toList();
    } catch (e) {
      print('Erreur searchComplaints: $e');
      return [];
    }
  }

  
  Future<List<Complaint>> getComplaintsByStatus(String status) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return [];

      final snapshot = await _firestore
          .collection('reclamations')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: status)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Complaint.fromMap(doc.data()))
          .where((c) => !c.isDeleted)
          .toList();
    } catch (e) {
      print('Erreur getComplaintsByStatus: $e');
      return [];
    }
  }

  
  Future<List<Complaint>> getComplaintsByCategory(String category) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return [];

      final snapshot = await _firestore
          .collection('reclamations')
          .where('userId', isEqualTo: userId)
          .where('category', isEqualTo: category)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Complaint.fromMap(doc.data()))
          .where((c) => !c.isDeleted)
          .toList();
    } catch (e) {
      print('Erreur getComplaintsByCategory: $e');
      return [];
    }
  }

  
  Future<void> createNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    required String? relatedReclamationId,
  }) async {
    try {
      await _firestore.collection('notifications').add({
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'relatedReclamationId': relatedReclamationId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 30)),
        ),
      });
    } catch (e) {
      print('Erreur createNotification: $e');
    }
  }

  
  Future<void> markAllNotificationsAsRead() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('read', isEqualTo: false)
          .get();

      if (snapshot.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'read': true});
      }
      await batch.commit();
    } catch (e) {
      print('Erreur markAllNotificationsAsRead: $e');
    }
  }
}