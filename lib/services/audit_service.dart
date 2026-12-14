import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/audit_log.dart';
extension QueryExtension on Query<Object?> {
  Query<Object?> offset(int offset) {
    return this;
  }
}


class AuditService {
  static final AuditService _instance = AuditService._internal();
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  factory AuditService() {
    return _instance;
  }

  AuditService._internal();

  
  static const String AUDIT_LOGS_COLLECTION = 'audit_logs';
  static const String ANOMALIES_COLLECTION = 'anomalies_detected';

  
  Future<String> logAction({
    required AuditActionType actionType,
    required AuditEntityType entityType,
    required String entityId,
    required String entityName,
    Map<String, dynamic>? changes,
    String? reason,
    String? ipAddress,
    String? userAgent,
    bool isSuccessful = true,
    String? errorMessage,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        print('AuditService: Pas d\'utilisateur connecté');
        return 'error';
      }

      
      final sensitiveHashes = <String, String>{};
      final redactedFields = <String>[];
      
      Map<String, dynamic> sanitizedChanges = {};
      if (changes != null) {
        sanitizedChanges = AuditLog.sanitizeChanges(
          changes,
          (foundSensitive) {
            for (final field in foundSensitive) {
              redactedFields.add(field);
              if (changes.containsKey(field)) {
                sensitiveHashes[field] =
                    AuditLog.hashSensitiveData(changes[field].toString());
              }
            }
            return sensitiveHashes;
          },
        );
      }

      
      final changesSummary = AuditLog.buildChangesSummary(sanitizedChanges);
      
      var log = AuditLog(
        id: _firestore.collection(AUDIT_LOGS_COLLECTION).doc().id,
        timestamp: DateTime.now(),
        userId: currentUser.uid,
        userRole: await _getUserRole(currentUser.uid),
        actionType: actionType,
        entityType: entityType,
        entityId: entityId,
        entityName: entityName,
        changes: sanitizedChanges,
        sensitiveFieldsHash: sensitiveHashes,
        changesSummary: changesSummary,
        status: isSuccessful ? AuditLogStatus.success : AuditLogStatus.failed,
        errorMessage: errorMessage,
        reason: reason,
        ipAddress: ipAddress,
        userAgent: userAgent,
        metadata: metadata ?? {},
        redactedFields: redactedFields,
        serverTimestamp: DateTime.now(),
      );

      
      final isSuspicious = await _detectAnomalies(log);
      
      if (isSuspicious) {
        log = log.copyWith(
          isSuspicious: true,
          suspicionReason: _generateSuspicionReason(log),
        );
      }

      
      await _firestore
          .collection(AUDIT_LOGS_COLLECTION)
          .doc(log.id)
          .set(log.toMap());

      return log.id;
    } catch (e) {
      print('Erreur AuditService.logAction: $e');
      rethrow;
    }
  }

  
  Future<List<AuditLog>> getLogs({
    int limit = 100,
    int offset = 0,
    AuditActionType? actionType,
    AuditEntityType? entityType,
    String? userId,
    String? entityId,
    DateTime? dateFrom,
    DateTime? dateTo,
    AuditLogStatus? status,
    bool? suspicious,
    String? searchQuery,
    String? advancedQuery,
  }) async {
    try {
      Query query =
          _firestore.collection(AUDIT_LOGS_COLLECTION).orderBy('timestamp', descending: true);

      
      if (actionType != null) {
        query = query.where('actionType', isEqualTo: actionType.toString().split('.').last);
      }
      if (entityType != null) {
        query = query.where('entityType', isEqualTo: entityType.toString().split('.').last);
      }
      if (userId != null) {
        query = query.where('userId', isEqualTo: userId);
      }
      if (entityId != null) {
        query = query.where('entityId', isEqualTo: entityId);
      }
      if (status != null) {
        query = query.where('status', isEqualTo: status.toString().split('.').last);
      }
      if (suspicious != null && suspicious) {
        query = query.where('isSuspicious', isEqualTo: true);
      }
      if (dateFrom != null) {
        query = query.where('timestamp', isGreaterThanOrEqualTo: dateFrom);
      }
      if (dateTo != null) {
        query = query.where('timestamp', isLessThanOrEqualTo: dateTo);
      }

      
      if (offset > 0) {
        query = query.offset(offset).limit(limit);
      } else {
        query = query.limit(limit);
      }

      final snapshot = await query.get();
      var logs = snapshot.docs.map((doc) => AuditLog.fromFirestore(doc)).toList();

      
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final q = searchQuery.toLowerCase();
        logs = logs
            .where((log) =>
                log.entityName.toLowerCase().contains(q) ||
                log.entityId.toLowerCase().contains(q) ||
                log.userId.toLowerCase().contains(q) ||
                log.changesSummary.toLowerCase().contains(q) ||
                log.reason?.toLowerCase().contains(q) == true)
            .toList();
      }

      
      if (advancedQuery != null && advancedQuery.isNotEmpty) {
        logs = logs.where((log) => _matchesAdvancedQuery(log, advancedQuery)).toList();
      }

      return logs;
    } catch (e) {
      print('Erreur AuditService.getLogs: $e');
      rethrow;
    }
  }

  
  bool _matchesAdvancedQuery(AuditLog log, String query) {
    if (query.isEmpty) return true;

    final conditions = query.split(RegExp(r'\s+(AND|OR|ET|OU)\s+'));

    for (final condition in conditions) {
      if (['AND', 'OR', 'ET', 'OU'].contains(condition)) continue;

      final negate = condition.startsWith('NOT ');
      final cleanCondition = negate ? condition.substring(4).trim() : condition.trim();

      if (!cleanCondition.contains(':')) continue;

      final parts = cleanCondition.split(':');
      if (parts.length != 2) continue;

      final field = parts[0].trim().toLowerCase();
      final value = parts[1].trim().toLowerCase();

      bool matches = false;

      switch (field) {
        case 'action':
          matches = log.actionType.toString().split('.').last.toLowerCase() == value;
          break;
        case 'entity':
          matches = log.entityType.toString().split('.').last.toLowerCase() == value;
          break;
        case 'userid':
          matches = log.userId.toLowerCase().contains(value);
          break;
        case 'status':
          matches = log.status.toString().split('.').last.toLowerCase() == value;
          break;
        case 'suspicious':
          matches = log.isSuspicious == (value == 'true');
          break;
      }

      if (negate) matches = !matches;
      if (!matches) return false;
    }

    return true;
  }

  
  Future<List<AuditLog>> getEntityTimeline(
    String entityId, {
    int limit = 500,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(AUDIT_LOGS_COLLECTION)
          .where('entityId', isEqualTo: entityId)
          .orderBy('timestamp', descending: false)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => AuditLog.fromFirestore(doc)).toList();
    } catch (e) {
      print('Erreur AuditService.getEntityTimeline: $e');
      rethrow;
    }
  }

  
  Future<List<AuditLog>> getUserActivity(
    String userId, {
    int limit = 200,
    DateTime? dateFrom,
  }) async {
    try {
      Query query = _firestore
          .collection(AUDIT_LOGS_COLLECTION)
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(limit);

      if (dateFrom != null) {
        query = query.where('timestamp', isGreaterThanOrEqualTo: dateFrom);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) => AuditLog.fromFirestore(doc)).toList();
    } catch (e) {
      print('Erreur AuditService.getUserActivity: $e');
      rethrow;
    }
  }

  
  Future<UserActivityStats> getUserStats(String userId) async {
    try {
      final logs = await getUserActivity(userId, limit: 500);
      
      final actionCounts = <String, int>{};
      final affectedEntities = <String>{};
      int failedCount = 0;
      int suspiciousCount = 0;

      for (final log in logs) {
        final action = log.actionType.toString().split('.').last;
        actionCounts[action] = (actionCounts[action] ?? 0) + 1;
        affectedEntities.add(log.entityType.toString().split('.').last);
        if (log.status == AuditLogStatus.failed) failedCount++;
        if (log.isSuspicious) suspiciousCount++;
      }

      
      final suspicionScore = _calculateSuspicionScore(
        logs,
        failedCount,
        suspiciousCount,
      );

      return UserActivityStats(
        userId: userId,
        userName: await _getUserName(userId),
        totalActions: logs.length,
        actionCounts: actionCounts,
        failedActions: failedCount,
        suspiciousActions: suspiciousCount,
        lastActionAt: logs.isNotEmpty ? logs.first.timestamp : null,
        firstActionAt: logs.isNotEmpty ? logs.last.timestamp : null,
        affectedEntities: affectedEntities.toList(),
        suspicionScore: suspicionScore,
      );
    } catch (e) {
      print('Erreur AuditService.getUserStats: $e');
      rethrow;
    }
  }

  
  Future<List<AnomalyDetected>> getUnresolvedAnomalies({
    AnomalySeverity? minSeverity,
  }) async {
    try {
      Query query = _firestore
          .collection(ANOMALIES_COLLECTION)
          .where('resolvedAt', isNull: true)
          .orderBy('detectedAt', descending: true);

      final snapshot = await query.get();
      var anomalies = snapshot.docs.map((doc) => AnomalyDetected.fromFirestore(doc)).toList();

      if (minSeverity != null) {
        final severityIndex = AnomalySeverity.values.indexOf(minSeverity);
        anomalies = anomalies.where((a) {
          return AnomalySeverity.values.indexOf(a.severity) >= severityIndex;
        }).toList();
      }

      return anomalies;
    } catch (e) {
      print('Erreur AuditService.getUnresolvedAnomalies: $e');
      rethrow;
    }
  }

  
  Future<List<AnomalyDetected>> getCriticalAnomalies() async {
    try {
      final snapshot = await _firestore
          .collection(ANOMALIES_COLLECTION)
          .where('severity', isEqualTo: 'critical')
          .where('resolvedAt', isNull: true)
          .orderBy('detectedAt', descending: true)
          .limit(10)
          .get();

      return snapshot.docs
          .map((doc) => AnomalyDetected.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('Erreur AuditService.getCriticalAnomalies: $e');
      return [];
    }
  }

  
  Future<Map<String, dynamic>> generateReport({
    required String type,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final now = DateTime.now();
      final start = startDate ?? _getStartDate(type, now);
      final end = endDate ?? now;

      var query = _firestore
          .collection(AUDIT_LOGS_COLLECTION)
          .where('timestamp', isGreaterThanOrEqualTo: start)
          .where('timestamp', isLessThanOrEqualTo: end);

      final snapshot = await query.get();
      final logs = snapshot.docs
          .map((doc) => AuditLog.fromFirestore(doc))
          .toList();

      final successCount = logs.where((l) => l.status == AuditLogStatus.success).length;
      final failureCount = logs.where((l) => l.status == AuditLogStatus.failed).length;
      final suspiciousCount = logs.where((l) => l.isSuspicious).length;
      final uniqueUsers = logs.map((l) => l.userId).toSet().length;

      final userCounts = <String, int>{};
      for (var log in logs) {
        userCounts[log.userId] = (userCounts[log.userId] ?? 0) + 1;
      }
      final topUsers = userCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topUsersStr = topUsers.take(3)
          .map((e) => '${e.key} (${e.value})')
          .join(', ');

      final successRate = logs.isEmpty 
          ? 0.0 
          : (successCount / logs.length) * 100;

      return {
        'type': type,
        'title': _getReportTitle(type),
        'generatedAt': DateTime.now().toIso8601String(),
        'period': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        },
        'sections': [
          {
            'title': 'Résumé des anomalies',
            'value': '$suspiciousCount anomalies suspectes détectées',
          },
          {
            'title': 'Utilisateurs les plus actifs',
            'value': topUsersStr.isEmpty ? 'N/A' : topUsersStr,
          },
          {
            'title': 'Analyse des défaillances',
            'value': '$failureCount échecs (${((failureCount / logs.length) * 100).toStringAsFixed(1)}%)',
          },
          {
            'title': 'Taux de succès',
            'value': '${successRate.toStringAsFixed(1)}%',
          },
          {
            'title': 'Total des logs',
            'value': '${logs.length} opérations enregistrées',
          },
          {
            'title': 'Utilisateurs uniques',
            'value': '$uniqueUsers utilisateurs',
          },
        ],
      };
    } catch (e) {
      print('Erreur AuditService.generateReport: $e');
      return {
        'title': 'Erreur',
        'sections': [
          {'title': 'Erreur', 'value': 'Impossible de générer le rapport'},
        ],
      };
    }
  }

  DateTime _getStartDate(String type, DateTime now) {
    switch (type) {
      case 'daily':
        return now.subtract(Duration(days: 1));
      case 'weekly':
        return now.subtract(Duration(days: 7));
      case 'monthly':
        return now.subtract(Duration(days: 30));
      default:
        return now.subtract(Duration(days: 1));
    }
  }

  String _getReportTitle(String type) {
    switch (type) {
      case 'daily':
        return 'Rapport Quotidien';
      case 'weekly':
        return 'Rapport Hebdomadaire';
      case 'monthly':
        return 'Rapport Mensuel';
      default:
        return 'Rapport';
    }
  }

  
  Future<void> resolveAnomaly(
    String anomalyId, {
    required String resolvedBy,
    required String resolution,
  }) async {
    try {
      await _firestore.collection(ANOMALIES_COLLECTION).doc(anomalyId).update({
        'resolvedBy': resolvedBy,
        'resolvedAt': Timestamp.now(),
        'resolution': resolution,
      });
    } catch (e) {
      print('Erreur AuditService.resolveAnomaly: $e');
      rethrow;
    }
  }

  
  Future<AuditStats> getAuditStats({DateTime? dateFrom}) async {
    try {
      Query query = _firestore.collection(AUDIT_LOGS_COLLECTION);

      if (dateFrom != null) {
        query = query.where('timestamp', isGreaterThanOrEqualTo: dateFrom);
      }

      final snapshot = await query.get();
      final logs = snapshot.docs.map((doc) => AuditLog.fromFirestore(doc)).toList();

      final actionCounts = <String, int>{};
      final entityCounts = <String, int>{};
      int successCount = 0;
      int failureCount = 0;
      int suspiciousCount = 0;
      final userIds = <String>{};

      final now = DateTime.now();
      final last24h = now.subtract(Duration(days: 1));
      int logsLast24h = 0;

      for (final log in logs) {
        final action = log.actionType.toString().split('.').last;
        actionCounts[action] = (actionCounts[action] ?? 0) + 1;

        final entity = log.entityType.toString().split('.').last;
        entityCounts[entity] = (entityCounts[entity] ?? 0) + 1;

        if (log.status == AuditLogStatus.success) {
          successCount++;
        } else if (log.status == AuditLogStatus.failed) {
          failureCount++;
        }

        if (log.isSuspicious) suspiciousCount++;
        userIds.add(log.userId);

        if (log.timestamp.isAfter(last24h)) logsLast24h++;
      }

      final anomalies = await getUnresolvedAnomalies();

      return AuditStats(
        totalLogs: logs.length,
        logsLast24h: logsLast24h,
        successCount: successCount,
        failureCount: failureCount,
        suspiciousCount: suspiciousCount,
        actionTypeDistribution: actionCounts,
        entityTypeDistribution: entityCounts,
        activeUsers: userIds.length,
        anomaliesDetected: anomalies.length,
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      print('Erreur AuditService.getAuditStats: $e');
      rethrow;
    }
  }

  
  Future<bool> _detectAnomalies(AuditLog log) async {
    try {
      if (log.actionType == AuditActionType.bulkDelete) {
        final recentDeletes = await getLogs(
          actionType: AuditActionType.bulkDelete,
          userId: log.userId,
          limit: 100,
        );

        final oneMinuteAgo = DateTime.now().subtract(Duration(minutes: 1));
        final bulkOpsInMinute =
            recentDeletes.where((l) => l.timestamp.isAfter(oneMinuteAgo)).length;

        if (bulkOpsInMinute > 3) {
          await _createAnomaly(
            type: 'BulkDeleteOperation',
            severity: AnomalySeverity.high,
            description:
                'L\'utilisateur ${log.userId} a effectué ${bulkOpsInMinute} suppressions en masse en 1 minute',
            affectedLogIds: [log.id],
            details: {'bulkOpsInMinute': bulkOpsInMinute},
          );
          return true;
        }
      }

      if (log.userRole == 'admin' || log.userRole == 'superadmin') {
        final hour = log.timestamp.hour;
        if (hour >= 23 || hour <= 1) {
          await _createAnomaly(
            type: 'MidnightOperation',
            severity: AnomalySeverity.medium,
            description:
                'L\'admin ${log.userId} a effectué une action à ${log.timestamp.hour}h (${log.actionType})',
            affectedLogIds: [log.id],
          );
          return true;
        }
      }

      if (log.status == AuditLogStatus.failed) {
        final recentFails = await getLogs(
          userId: log.userId,
          status: AuditLogStatus.failed,
          limit: 50,
        );

        final fiveMinutesAgo = DateTime.now().subtract(Duration(minutes: 5));
        final failsInWindow =
            recentFails.where((l) => l.timestamp.isAfter(fiveMinutesAgo)).length;

        if (failsInWindow >= 3) {
          await _createAnomaly(
            type: 'MultipleFailures',
            severity: AnomalySeverity.medium,
            description:
                'L\'utilisateur ${log.userId} a enregistré $failsInWindow échecs en 5 minutes',
            affectedLogIds: recentFails.take(failsInWindow).map((l) => l.id).toList(),
            details: {'failureCount': failsInWindow},
          );
          return true;
        }
      }

      if (log.actionType == AuditActionType.update &&
          log.entityType == AuditEntityType.appUser) {
        if (log.changes.containsKey('role')) {
          await _createAnomaly(
            type: 'RoleChange',
            severity: AnomalySeverity.critical,
            description:
                'L\'utilisateur ${log.entityId} a eu son rôle changé par ${log.userId}',
            affectedLogIds: [log.id],
            details: log.changes['role'],
          );
          return true;
        }
      }

      return false;
    } catch (e) {
      print('Erreur _detectAnomalies: $e');
      return false;
    }
  }

  Future<void> _createAnomaly({
    required String type,
    required AnomalySeverity severity,
    required String description,
    required List<String> affectedLogIds,
    Map<String, dynamic>? details,
  }) async {
    try {
      final anomaly = AnomalyDetected(
        id: _firestore.collection(ANOMALIES_COLLECTION).doc().id,
        detectedAt: DateTime.now(),
        severity: severity,
        type: type,
        description: description,
        affectedLogIds: affectedLogIds,
        details: details ?? {},
      );

      await _firestore
          .collection(ANOMALIES_COLLECTION)
          .doc(anomaly.id)
          .set(anomaly.toMap());
    } catch (e) {
      print('Erreur _createAnomaly: $e');
    }
  }

  String _generateSuspicionReason(AuditLog log) {
    final reasons = <String>[];
    
    if (log.status == AuditLogStatus.failed) {
      reasons.add('Opération échouée');
    }
    
    if (log.userRole == 'admin' && log.actionType == AuditActionType.bulkDelete) {
      reasons.add('Suppression en masse');
    }
    
    if (log.actionType == AuditActionType.statusChange) {
      reasons.add('Changement de statut');
    }

    return reasons.isEmpty ? 'Activité détectée comme suspecte' : reasons.join(', ');
  }

  Future<String> _getUserRole(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      return doc.get('role') as String? ?? 'client';
    } catch (e) {
      print('Erreur _getUserRole: $e');
      return 'unknown';
    }
  }

  Future<String> _getUserName(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      return doc.get('name') as String? ?? userId;
    } catch (e) {
      return userId;
    }
  }

  double _calculateSuspicionScore(
    List<AuditLog> logs,
    int failedCount,
    int suspiciousCount,
  ) {
    if (logs.isEmpty) return 0.0;

    double score = 0.0;

    final failureRatio = failedCount / logs.length;
    score += failureRatio * 30;

    final suspiciousRatio = suspiciousCount / logs.length;
    score += suspiciousRatio * 40;

    if (logs.isNotEmpty) {
      final oldestLog = logs.last;
      final daysDifference =
          DateTime.now().difference(oldestLog.timestamp).inDays + 1;
      final actionsPerDay = logs.length / daysDifference;
      if (actionsPerDay > 100) score += 30;
      else if (actionsPerDay > 50) score += 20;
    }

    return score.clamp(0.0, 100.0);
  }
}


extension AuditLogCopy on AuditLog {
  AuditLog copyWith({
    String? id,
    DateTime? timestamp,
    String? userId,
    String? userRole,
    AuditActionType? actionType,
    AuditEntityType? entityType,
    String? entityId,
    String? entityName,
    Map<String, dynamic>? changes,
    Map<String, String>? sensitiveFieldsHash,
    String? changesSummary,
    AuditLogStatus? status,
    String? errorMessage,
    String? reason,
    String? ipAddress,
    String? userAgent,
    String? country,
    String? city,
    Map<String, dynamic>? metadata,
    List<String>? redactedFields,
    DateTime? serverTimestamp,
    bool? isSuspicious,
    String? suspicionReason,
    DateTime? resolvedAt,
  }) {
    return AuditLog(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      userId: userId ?? this.userId,
      userRole: userRole ?? this.userRole,
      actionType: actionType ?? this.actionType,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      entityName: entityName ?? this.entityName,
      changes: changes ?? this.changes,
      sensitiveFieldsHash: sensitiveFieldsHash ?? this.sensitiveFieldsHash,
      changesSummary: changesSummary ?? this.changesSummary,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      reason: reason ?? this.reason,
      ipAddress: ipAddress ?? this.ipAddress,
      userAgent: userAgent ?? this.userAgent,
      country: country ?? this.country,
      city: city ?? this.city,
      metadata: metadata ?? this.metadata,
      redactedFields: redactedFields ?? this.redactedFields,
      serverTimestamp: serverTimestamp ?? this.serverTimestamp,
      isSuspicious: isSuspicious ?? this.isSuspicious,
      suspicionReason: suspicionReason ?? this.suspicionReason,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}