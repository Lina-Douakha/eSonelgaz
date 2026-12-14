import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/connection_request.dart';
import '../../models/audit_log.dart';
import 'audit_service.dart';

class ConnectionRequestService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final AuditService _auditService = AuditService();

  CollectionReference get _col => _firestore.collection('connection_requests');

  Future<String?> createRequest(ConnectionRequest request) async {
    try {
      final doc = await _col.add(request.toMap());

      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.connectionRequest,
        entityId: doc.id,
        entityName: request.fullName,
        changes: {
          'fullName': request.fullName,
          'serviceType': request.serviceType,
          'localType': request.localType,
          'alreadyConnected': request.alreadyConnected,
          'documentCount': request.documents.length,
          'cin': request.cin, 
          'address': request.address,
          'phone': request.phone, 
        },
        reason: 'User connection request creation',
      );

      return doc.id;
    } catch (e) {
      print('Erreur création demande de raccordement: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.connectionRequest,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: request.fullName,
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Connection request creation failed',
      );

      return null;
    }
  }

  
  
  
  Future<String?> uploadDocumentFile({
    required String docKey,
    required String fileName,
    File? file,
    Uint8List? bytes,
  }) async {
    try {
      final userId = _auth.currentUser?.uid ?? 'anonymous';
      final path =
          'connection_requests/$userId/${DateTime.now().millisecondsSinceEpoch}_${docKey}_$fileName';
      final ref = _storage.ref().child(path);

      UploadTask uploadTask;
      if (file != null) {
        uploadTask = ref.putFile(file);
      } else if (bytes != null) {
        uploadTask = ref.putData(bytes);
      } else {
        return null;
      }

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      
      await _auditService.logAction(
        actionType: AuditActionType.fileUpload,
        entityType: AuditEntityType.connectionRequest,
        entityId: userId,
        entityName: fileName,
        changes: {
          'fileName': fileName,
          'docKey': docKey,
          'fileSize': file != null
              ? await file.length()
              : (bytes?.length ?? 0),
        },
        reason: 'Document upload for connection request',
      );

      return downloadUrl;
    } catch (e) {
      print('Erreur upload document $docKey: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.fileUpload,
        entityType: AuditEntityType.connectionRequest,
        entityId: _auth.currentUser?.uid ?? 'anonymous',
        entityName: fileName,
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Document upload failed',
      );

      return null;
    }
  }

  
  Stream<List<ConnectionRequest>> getUserRequestsStream() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return Stream.value([]);

    return _col
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ConnectionRequest.fromMap(
                d.id, d.data() as Map<String, dynamic>))
            .toList());
  }

  
  Stream<List<ConnectionRequest>> getAllRequestsStream() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ConnectionRequest.fromMap(
                d.id, d.data() as Map<String, dynamic>))
            .toList());
  }

  
  
  Future<void> updateRequest(ConnectionRequest request) async {
    try {
      
      final oldDoc = await _col.doc(request.id).get();
      final oldData = oldDoc.data() as Map<String, dynamic>? ?? {};
      final oldStatus = oldData['status'] ?? 'Dossier reçu';
      final oldNotes = oldData['notes'];

      await _col.doc(request.id).update(request.toUpdateMap());

      
      final changes = <String, dynamic>{};

      if (oldStatus != request.status) {
        changes['status'] = {
          'before': oldStatus,
          'after': request.status,
        };
      }

      if (oldNotes != request.notes) {
        changes['notes'] = {
          'before': oldNotes,
          'after': request.notes,
        };
      }

      if (oldData['documentUrls'] != request.documentUrls) {
        changes['documentUrls'] = {
          'before': (oldData['documentUrls'] as Map?)?.keys.toList() ?? [],
          'after': request.documentUrls.keys.toList(),
        };
      }

      if (oldData['statusSeen'] != false) {
        changes['statusSeen'] = {
          'before': oldData['statusSeen'] ?? true,
          'after': false,
        };
      }

      if (changes.isNotEmpty) {
        await _auditService.logAction(
          actionType: AuditActionType.statusChange,
          entityType: AuditEntityType.connectionRequest,
          entityId: request.id,
          entityName: request.fullName,
          changes: changes,
          reason: 'Admin update connection request',
        );
      }
    } catch (e) {
      print('Erreur mise à jour demande: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.connectionRequest,
        entityId: request.id,
        entityName: request.fullName,
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Connection request update failed',
      );

      rethrow;
    }
  }

  
  Future<void> deleteRequest(String requestId) async {
    try {
      
      final doc = await _col.doc(requestId).get();
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final fullName = data['fullName'] ?? 'Connection Request';

      await _col.doc(requestId).delete();

      
      await _auditService.logAction(
        actionType: AuditActionType.delete,
        entityType: AuditEntityType.connectionRequest,
        entityId: requestId,
        entityName: fullName,
        changes: {
          'deleted': true,
        },
        reason: 'Admin deletion of connection request',
      );
    } catch (e) {
      print('Erreur suppression demande: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.delete,
        entityType: AuditEntityType.connectionRequest,
        entityId: requestId,
        entityName: 'Connection Request',
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Connection request deletion failed',
      );

      rethrow;
    }
  }

  
  Future<ConnectionRequest?> getRequestById(String requestId) async {
    try {
      final doc = await _col.doc(requestId).get();
      if (doc.exists) {
        return ConnectionRequest.fromMap(
            doc.id, doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      print('Erreur récupération demande: $e');
      return null;
    }
  }

  
  Future<void> markRequestAsSeen(String requestId) async {
    try {
      await _col.doc(requestId).update({
        'statusSeen': true,
      });

      
      final doc = await _col.doc(requestId).get();
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final fullName = data['fullName'] ?? 'Connection Request';

      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.connectionRequest,
        entityId: requestId,
        entityName: fullName,
        changes: {
          'statusSeen': {
            'before': false,
            'after': true,
          },
        },
        reason: 'User viewed connection request status',
      );
    } catch (e) {
      print('Erreur marquage demande comme vue: $e');

      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.connectionRequest,
        entityId: requestId,
        entityName: 'Connection Request',
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Failed to mark request as seen',
      );

      rethrow;
    }
  }

  
  Future<int> getUnseenRequestsCount() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return 0;

      final snapshot = await _col
          .where('userId', isEqualTo: userId)
          .where('statusSeen', isEqualTo: false)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      print('Erreur comptage notifications: $e');
      return 0;
    }
  }

  
  Stream<int> getUnseenRequestsCountStream() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return Stream.value(0);

    return _col
        .where('userId', isEqualTo: userId)
        .where('statusSeen', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }
}