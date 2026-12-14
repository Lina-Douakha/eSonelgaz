import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/announcement.dart';
import '../../models/audit_log.dart';
import 'audit_service.dart';




class AnnouncementService {
  final CollectionReference _collection =
      FirebaseFirestore.instance.collection('announcements');
  final AuditService _auditService = AuditService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  
  Stream<List<Announcement>> getAnnouncementsForUser(String userId) {
    return _collection
        .where('status', isEqualTo: 'Publiée')
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .asyncMap((snap) async {
      final announcements = <Announcement>[];
      
      for (var doc in snap.docs) {
        try {
          final announcement = Announcement.fromFirestore(doc);
          
          try {
            final userReadDoc = await _collection
                .doc(announcement.id)
                .collection('userReads')
                .doc(userId)
                .get();
            
            announcement.userRead = userReadDoc.exists 
                ? (userReadDoc['read'] ?? false) 
                : false;
          } catch (e) {
            print('Erreur lecture statut annonce: $e');
            announcement.userRead = false;
          }
          
          announcements.add(announcement);
        } catch (e) {
          print('Erreur parsing annonce: $e');
        }
      }
      
      
      announcements.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      return announcements;
    })
    .handleError((error, stackTrace) {
      print('Erreur stream annonces: $error');
      return [];
    });
  }

  
  Stream<List<Announcement>> getAllAnnouncementsStream() {
    return _collection
        .snapshots()
        .map((snap) {
          final announcements = snap.docs
              .map((d) => Announcement.fromFirestore(d))
              .toList();
          
          announcements.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return announcements;
        })
        .handleError((error, stackTrace) {
          print('Erreur stream annonces admin: $error');
          return [];
        });
  }

  
  Stream<int> getUnreadCountStream(String userId) {
    return _collection
        .where('status', isEqualTo: 'Publiée')
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .asyncMap((snap) async {
      int unreadCount = 0;
      
      for (var doc in snap.docs) {
        try {
          final userReadDoc = await _collection
              .doc(doc.id)
              .collection('userReads')
              .doc(userId)
              .get();
          
          bool isRead = userReadDoc.exists 
              ? (userReadDoc['read'] ?? false) 
              : false;
          if (!isRead) unreadCount++;
        } catch (e) {
          unreadCount++;
        }
      }
      
      return unreadCount;
    })
    .handleError((error, stackTrace) {
      print('Erreur stream compte non lues: $error');
      return 0;
    });
  }

  
  Future<bool> markAsRead(String announcementId, String userId) async {
    try {
      await _collection
          .doc(announcementId)
          .collection('userReads')
          .doc(userId)
          .set({
        'read': true,
        'readAt': Timestamp.now(),
      });
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.announcement,
        entityId: announcementId,
        entityName: 'Announcement $announcementId',
        changes: {
          'userRead': {
            'before': false,
            'after': true,
            'forUser': userId,
          },
        },
      );
      
      return true;
    } catch (e) {
      print('Erreur marquer comme lue: $e');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.announcement,
        entityId: announcementId,
        entityName: 'Announcement $announcementId',
        isSuccessful: false,
        errorMessage: e.toString(),
      );
      
      return false;
    }
  }

  
  Future<bool> markAsUnread(String announcementId, String userId) async {
    try {
      await _collection
          .doc(announcementId)
          .collection('userReads')
          .doc(userId)
          .set({
        'read': false,
        'readAt': null,
      });
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.announcement,
        entityId: announcementId,
        entityName: 'Announcement $announcementId',
        changes: {
          'userRead': {
            'before': true,
            'after': false,
            'forUser': userId,
          },
        },
      );
      
      return true;
    } catch (e) {
      print('Erreur marquer comme non lue: $e');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.announcement,
        entityId: announcementId,
        entityName: 'Announcement $announcementId',
        isSuccessful: false,
        errorMessage: e.toString(),
      );
      
      return false;
    }
  }

  
  Future<bool> createAnnouncement({
    required String title,
    required String content,
    required String category,
    DateTime? expiryDate,
    required String createdBy,
    String initialStatus = 'Brouillon',
  }) async {
    try {
      final docRef = await _collection.add({
        'title': title,
        'content': content,
        'category': category,
        'status': initialStatus,
        'createdAt': Timestamp.now(),
        'publishedAt': initialStatus == 'Publiée' ? Timestamp.now() : null,
        'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate) : null,
        'isDeleted': false,
        'createdBy': createdBy,
      });
      
      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.announcement,
        entityId: docRef.id,
        entityName: title,
        changes: {
          'title': title,
          'content': content,
          'category': category,
          'status': initialStatus,
          'expiryDate': expiryDate?.toString(),
        },
        reason: 'Création d\'annonce',
      );
      
      return true;
    } catch (e) {
      print('Erreur création annonce: $e');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.announcement,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: title,
        isSuccessful: false,
        errorMessage: e.toString(),
      );
      
      return false;
    }
  }

  
  Future<bool> updateAnnouncement({
    required String id,
    required String title,
    required String content,
    required String category,
    DateTime? expiryDate,
  }) async {
    try {
      
      final oldDoc = await _collection.doc(id).get();
      final oldData = oldDoc.data() as Map<String, dynamic>? ?? {};
      
      
      final updates = {
        'title': title,
        'content': content,
        'category': category,
        'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate) : null,
      };
      
      await _collection.doc(id).update(updates);
      
      
      final changes = <String, dynamic>{};
      updates.forEach((key, newValue) {
        if (oldData[key] != newValue) {
          changes[key] = {
            'before': oldData[key],
            'after': newValue,
          };
        }
      });
      
      if (changes.isNotEmpty) {
        await _auditService.logAction(
          actionType: AuditActionType.update,
          entityType: AuditEntityType.announcement,
          entityId: id,
          entityName: title,
          changes: changes,
          reason: 'Mise à jour d\'annonce',
        );
      }
      
      return true;
    } catch (e) {
      print('Erreur mise à jour annonce: $e');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.update,
        entityType: AuditEntityType.announcement,
        entityId: id,
        entityName: title,
        isSuccessful: false,
        errorMessage: e.toString(),
      );
      
      return false;
    }
  }

  
  Future<bool> updateStatus({
    required String id,
    required String newStatus,
  }) async {
    try {
      
      final oldDoc = await _collection.doc(id).get();
      final oldStatus = oldDoc.get('status') ?? 'Brouillon';
      
      final data = <String, dynamic>{'status': newStatus};
      if (newStatus == 'Publiée') {
        data['publishedAt'] = Timestamp.now();
      }
      
      await _collection.doc(id).update(data);
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.announcement,
        entityId: id,
        entityName: oldDoc.get('title') ?? 'Announcement $id',
        changes: {
          'status': {
            'before': oldStatus,
            'after': newStatus,
          },
        },
        reason: 'Changement de statut: $oldStatus → $newStatus',
      );
      
      return true;
    } catch (e) {
      print('Erreur mise à jour statut: $e');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.announcement,
        entityId: id,
        entityName: 'Announcement $id',
        isSuccessful: false,
        errorMessage: e.toString(),
      );
      
      return false;
    }
  }

  
  Future<bool> deleteAnnouncement(String id) async {
    try {
      final oldDoc = await _collection.doc(id).get();
      
      await _collection.doc(id).update({'isDeleted': true});
      
      
      await _auditService.logAction(
        actionType: AuditActionType.softDelete,
        entityType: AuditEntityType.announcement,
        entityId: id,
        entityName: oldDoc.get('title') ?? 'Announcement $id',
        changes: {
          'isDeleted': {
            'before': false,
            'after': true,
          },
        },
        reason: 'Suppression d\'annonce',
      );
      
      return true;
    } catch (e) {
      print('Erreur suppression annonce: $e');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.softDelete,
        entityType: AuditEntityType.announcement,
        entityId: id,
        entityName: 'Announcement $id',
        isSuccessful: false,
        errorMessage: e.toString(),
      );
      
      return false;
    }
  }

  
  Future<bool> restoreAnnouncement(String id) async {
    try {
      final oldDoc = await _collection.doc(id).get();
      
      await _collection.doc(id).update({'isDeleted': false});
      
      
      await _auditService.logAction(
        actionType: AuditActionType.restore,
        entityType: AuditEntityType.announcement,
        entityId: id,
        entityName: oldDoc.get('title') ?? 'Announcement $id',
        changes: {
          'isDeleted': {
            'before': true,
            'after': false,
          },
        },
        reason: 'Restauration d\'annonce',
      );
      
      return true;
    } catch (e) {
      print('Erreur restauration annonce: $e');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.restore,
        entityType: AuditEntityType.announcement,
        entityId: id,
        entityName: 'Announcement $id',
        isSuccessful: false,
        errorMessage: e.toString(),
      );
      
      return false;
    }
  }

  
  Future<Announcement?> getAnnouncementDetails(
    String announcementId,
    String userId,
  ) async {
    try {
      final doc = await _collection.doc(announcementId).get();
      if (!doc.exists) return null;

      final announcement = Announcement.fromFirestore(doc);

      try {
        final userReadDoc = await _collection
            .doc(announcementId)
            .collection('userReads')
            .doc(userId)
            .get();
        
        announcement.userRead = userReadDoc.exists 
            ? (userReadDoc['read'] ?? false) 
            : false;
      } catch (e) {
        announcement.userRead = false;
      }

      return announcement;
    } catch (e) {
      print('Erreur récupération annonce: $e');
      return null;
    }
  }
}