import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user.dart';
import 'user_pdf_generator.dart';
import '../../models/audit_log.dart';
import 'audit_service.dart';

class UserService {
  final CollectionReference<Map<String, dynamic>> _col =
      FirebaseFirestore.instance.collection('users');
  final AuditService _auditService = AuditService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<List<AppUser>> getAllUsersStream() {
    return _col.snapshots().map(
          (snap) => snap.docs.map((d) => AppUser.fromFirestore(d)).toList(),
        );
  }

  Future<bool> toggleBlock(String userId, bool newBlockedValue) async {
    try {
      
      final oldDoc = await _col.doc(userId).get();
      final oldBlocked = oldDoc.get('isBlocked') as bool? ?? false;
      final userName = oldDoc.get('name') as String? ?? 'User $userId';

      await _col.doc(userId).update({
        'isBlocked': newBlockedValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      
      await _auditService.logAction(
        actionType: AuditActionType.update,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: userName,
        changes: {
          'isBlocked': {
            'before': oldBlocked,
            'after': newBlockedValue,
          },
        },
        reason: newBlockedValue
            ? 'Admin blocked user account'
            : 'Admin unblocked user account',
      );

      return true;
    } catch (e) {
      print('Erreur toggle block: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.update,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: 'User $userId',
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Toggle block failed',
      );

      return false;
    }
  }

  Future<bool> softDelete(String userId) async {
    try {
      
      final oldDoc = await _col.doc(userId).get();
      final userName = oldDoc.get('name') as String? ?? 'User $userId';
      final userEmail = oldDoc.get('email') as String? ?? 'unknown';

      await _col.doc(userId).update({
        'isDeleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      
      await _auditService.logAction(
        actionType: AuditActionType.softDelete,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: userName,
        changes: {
          'isDeleted': {
            'before': false,
            'after': true,
          },
        },
        reason: 'Admin soft deleted user account',
      );

      return true;
    } catch (e) {
      print('Erreur soft delete: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.softDelete,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: 'User $userId',
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Soft delete failed',
      );

      return false;
    }
  }

  Future<bool> restore(String userId) async {
    try {
      
      final oldDoc = await _col.doc(userId).get();
      final userName = oldDoc.get('name') as String? ?? 'User $userId';

      await _col.doc(userId).update({
        'isDeleted': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      
      await _auditService.logAction(
        actionType: AuditActionType.restore,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: userName,
        changes: {
          'isDeleted': {
            'before': true,
            'after': false,
          },
        },
        reason: 'Admin restored user account',
      );

      return true;
    } catch (e) {
      print('Erreur restore: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.restore,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: 'User $userId',
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Restore failed',
      );

      return false;
    }
  }

  Future<bool> updateRole(String userId, String newRole) async {
    try {
      
      final oldDoc = await _col.doc(userId).get();
      final oldRole = oldDoc.get('role') as String? ?? 'client';
      final userName = oldDoc.get('name') as String? ?? 'User $userId';

      await _col.doc(userId).update({
        'role': newRole,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      
      await _auditService.logAction(
        actionType: AuditActionType.update,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: userName,
        changes: {
          'role': {
            'before': oldRole,
            'after': newRole,
          },
        },
        reason: 'Admin changed user role: $oldRole → $newRole',
      );

      return true;
    } catch (e) {
      print('Erreur update role: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.update,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: 'User $userId',
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Role update failed',
      );

      return false;
    }
  }

  Future<String> generateUsersPdf(List<AppUser> users) async {
    try {
      
      await _auditService.logAction(
        actionType: AuditActionType.dataExport,
        entityType: AuditEntityType.appUser,
        entityId: 'bulk_export_${DateTime.now().millisecondsSinceEpoch}',
        entityName: 'Users PDF Export',
        changes: {
          'userCount': users.length,
          'exportType': 'PDF',
        },
        reason: 'Admin exported users list to PDF',
        metadata: {
          'userIds': users.map((u) => u.userId).toList(),
        },
      );

      final pdfGenerator = UserPdfGenerator();
      return await pdfGenerator.generateUsersPdfFromList(users);
    } catch (e) {
      print('Erreur lors de la génération du PDF, $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.dataExport,
        entityType: AuditEntityType.appUser,
        entityId: 'bulk_export_${DateTime.now().millisecondsSinceEpoch}',
        entityName: 'Users PDF Export',
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Users PDF export failed',
      );

      rethrow;
    }
  }

  
  Future<String> generateDetailedUserPdf(AppUser user) async {
    try {
      final connectionRequests = await getConnectionRequestsCreatedByUser(user.userId);
      final complaints = await getComplaintsCreatedByUser(user.userId);

      
      await _auditService.logAction(
        actionType: AuditActionType.dataExport,
        entityType: AuditEntityType.appUser,
        entityId: user.userId,
        entityName: user.name,
        changes: {
          'exportType': 'Detailed PDF',
          'complaintsCount': complaints.length,
          'connectionRequestsCount': connectionRequests.length,
        },
        reason: 'Admin exported detailed user report to PDF',
      );

      final pdfGenerator = UserPdfGenerator();
      return await pdfGenerator.generateDetailedUserPdf(
        user,
        connectionRequests,
        complaints,
      );
    } catch (e) {
      print('Erreur lors de la génération du PDF détaillé: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.dataExport,
        entityType: AuditEntityType.appUser,
        entityId: user.userId,
        entityName: user.name,
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Detailed user PDF export failed',
      );

      rethrow;
    }
  }

  
  Future<List<Map<String, dynamic>>> getComplaintsCreatedByUser(String userId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('reclamations')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'subject': data['subject'] ?? 'Sans titre',
          'description': data['description'] ?? '-',
          'category': data['category'] ?? '-',
          'status': data['status'] ?? 'En attente',
          'createdAt': data['createdAt'],
        };
      }).toList();
    } catch (e) {
      print('Erreur getComplaintsCreatedByUser: $e');
      return [];
    }
  }

  
  Future<List<Map<String, dynamic>>> getConnectionRequestsCreatedByUser(String userId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('connection_requests')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'serviceType': data['serviceType'] ?? '-',
          'fullName': data['fullName'] ?? 'Inconnu',
          'status': data['status'] ?? 'Dossier reçu',
          'createdAt': data['createdAt'],
        };
      }).toList();
    } catch (e) {
      print('Erreur getConnectionRequestsCreatedByUser: $e');
      return [];
    }
  }
}