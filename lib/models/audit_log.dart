import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';


enum AuditActionType {
  create,
  update,
  delete,
  softDelete,
  restore,
  bulkUpdate,
  bulkDelete,
  login,
  logout,
  fileUpload,
  fileDelete,
  statusChange,
  dataExport,
  settingsChange,
}


enum AuditEntityType {
  announcement,
  appUser,
  complaint,
  connectionRequest,
  system,
  other,
}


enum AuditLogStatus {
  success,
  failed,
  pending,
  partialSuccess, failure,
}


enum AnomalySeverity {
  low,
  medium,
  high,
  critical,
}



class AuditLog {
  final String id;
  final DateTime timestamp;
  final String userId; 
  final String userRole; 
  final AuditActionType actionType;
  final AuditEntityType entityType;
  final String entityId; 
  final String entityName; 
  
  
  
  final Map<String, dynamic> changes;
  
  
  
  final Map<String, String> sensitiveFieldsHash;
  
  
  final String changesSummary;
  
  final AuditLogStatus status;
  final String? errorMessage;
  final String? reason; 
  final String? ipAddress;
  final String? userAgent;
  final String? country;
  final String? city;
  
  
  final Map<String, dynamic> metadata;
  
  
  final List<String> redactedFields;
  
  
  final DateTime serverTimestamp;
  
  
  final bool isSuspicious;
  final String? suspicionReason;
  final DateTime? resolvedAt;

  AuditLog({
    required this.id,
    required this.timestamp,
    required this.userId,
    required this.userRole,
    required this.actionType,
    required this.entityType,
    required this.entityId,
    required this.entityName,
    this.changes = const {},
    this.sensitiveFieldsHash = const {},
    this.changesSummary = '',
    this.status = AuditLogStatus.success,
    this.errorMessage,
    this.reason,
    this.ipAddress,
    this.userAgent,
    this.country,
    this.city,
    this.metadata = const {},
    this.redactedFields = const [],
    required this.serverTimestamp,
    this.isSuspicious = false,
    this.suspicionReason,
    this.resolvedAt,
  });

  
  Map<String, dynamic> toMap() {
    return {
      'timestamp': timestamp,
      'userId': userId,
      'userRole': userRole,
      'actionType': actionType.toString().split('.').last,
      'entityType': entityType.toString().split('.').last,
      'entityId': entityId,
      'entityName': entityName,
      'changes': changes,
      'sensitiveFieldsHash': sensitiveFieldsHash,
      'changesSummary': changesSummary,
      'status': status.toString().split('.').last,
      'errorMessage': errorMessage,
      'reason': reason,
      'ipAddress': ipAddress,
      'userAgent': userAgent,
      'country': country,
      'city': city,
      'metadata': metadata,
      'redactedFields': redactedFields,
      'serverTimestamp': Timestamp.fromDate(serverTimestamp),
      'isSuspicious': isSuspicious,
      'suspicionReason': suspicionReason,
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }

  
  factory AuditLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AuditLog(
      id: doc.id,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      userId: data['userId'] as String? ?? 'unknown',
      userRole: data['userRole'] as String? ?? 'client',
      actionType: _parseActionType(data['actionType']),
      entityType: _parseEntityType(data['entityType']),
      entityId: data['entityId'] as String? ?? '',
      entityName: data['entityName'] as String? ?? '',
      changes: (data['changes'] as Map<String, dynamic>?) ?? {},
      sensitiveFieldsHash: (data['sensitiveFieldsHash'] as Map<String, dynamic>?)
              ?.cast<String, String>() ??
          {},
      changesSummary: data['changesSummary'] as String? ?? '',
      status: _parseStatus(data['status']),
      errorMessage: data['errorMessage'] as String?,
      reason: data['reason'] as String?,
      ipAddress: data['ipAddress'] as String?,
      userAgent: data['userAgent'] as String?,
      country: data['country'] as String?,
      city: data['city'] as String?,
      metadata: (data['metadata'] as Map<String, dynamic>?) ?? {},
      redactedFields: ((data['redactedFields'] as List?)?.cast<String>() ?? []),
      serverTimestamp:
          (data['serverTimestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isSuspicious: data['isSuspicious'] as bool? ?? false,
      suspicionReason: data['suspicionReason'] as String?,
      resolvedAt: (data['resolvedAt'] as Timestamp?)?.toDate(),
    );
  }

  
  static const Set<String> SENSITIVE_FIELDS = {
    'password',
    'passwordHash',
    'token',
    'refreshToken',
    'accessToken',
    'apiKey',
    'secret',
    'pin',
    'cin',
    'ssn',
    'creditCard',
    'bankAccount',
    'iban',
    'bic',
    'privateKey',
  };

  
  static String maskSensitiveData(String value) {
    if (value.length <= 4) return 'XXXX';
    return 'X' * (value.length - 4) + value.substring(value.length - 4);
  }

  
  static String hashSensitiveData(String value) {
    return sha256.convert(utf8.encode(value)).toString();
  }

  
  static Map<String, dynamic> sanitizeChanges(
    Map<String, dynamic> changes,
    Map<String, String> Function(Set<String>) onSensitiveFound,
  ) {
    final sanitized = <String, dynamic>{};
    final foundSensitive = <String>{};

    changes.forEach((key, value) {
      if (SENSITIVE_FIELDS.contains(key.toLowerCase())) {
        foundSensitive.add(key);
        
      } else {
        sanitized[key] = value;
      }
    });

    
    onSensitiveFound(foundSensitive);

    return sanitized;
  }

  
  static String buildChangesSummary(Map<String, dynamic> changes) {
    if (changes.isEmpty) return 'Aucun changement';

    final summaries = <String>[];
    changes.forEach((key, value) {
      if (value is Map && value.containsKey('before') && value.containsKey('after')) {
        final before = value['before'];
        final after = value['after'];
        summaries.add('$key: $before → $after');
      }
    });

    return summaries.isEmpty ? 'Changements appliqués' : summaries.join(', ');
  }

  
  Map<String, dynamic> toDisplayMap() {
    final display = <String, dynamic>{
      'id': id,
      'timestamp': timestamp.toString(),
      'userId': userId,
      'userRole': userRole,
      'actionType': actionType.toString().split('.').last,
      'entityType': entityType.toString().split('.').last,
      'entityId': entityId,
      'entityName': entityName,
      'changesSummary': changesSummary,
      'status': status.toString().split('.').last,
      'reason': reason,
      'ipAddress': ipAddress,
      'country': country,
      'city': city,
    };

    
    final displayChanges = <String, dynamic>{};
    changes.forEach((key, value) {
      if (redactedFields.contains(key)) {
        displayChanges[key] = 'REDACTED';
      } else {
        displayChanges[key] = value;
      }
    });
    display['changes'] = displayChanges;

    if (isSuspicious) {
      display['suspicious'] = true;
      display['suspicionReason'] = suspicionReason;
    }

    return display;
  }

  static AuditActionType _parseActionType(dynamic value) {
    if (value == null) return AuditActionType.update;
    final str = value.toString().toLowerCase();
    return AuditActionType.values.firstWhere(
      (e) => e.toString().split('.').last == str,
      orElse: () => AuditActionType.update,
    );
  }

  static AuditEntityType _parseEntityType(dynamic value) {
    if (value == null) return AuditEntityType.other;
    final str = value.toString().toLowerCase();
    return AuditEntityType.values.firstWhere(
      (e) => e.toString().split('.').last == str,
      orElse: () => AuditEntityType.other,
    );
  }

  static AuditLogStatus _parseStatus(dynamic value) {
    if (value == null) return AuditLogStatus.success;
    final str = value.toString().toLowerCase();
    return AuditLogStatus.values.firstWhere(
      (e) => e.toString().split('.').last == str,
      orElse: () => AuditLogStatus.success,
    );
  }

  @override
  String toString() => 'AuditLog($id, $actionType on $entityType.$entityId)';
}


class AnomalyDetected {
  final String id;
  final DateTime detectedAt;
  final AnomalySeverity severity;
  final String type; 
  final String description;
  final List<String> affectedLogIds;
  final Map<String, dynamic> details;
  final String? resolvedBy;
  final DateTime? resolvedAt;
  final String? resolution;

  AnomalyDetected({
    required this.id,
    required this.detectedAt,
    required this.severity,
    required this.type,
    required this.description,
    this.affectedLogIds = const [],
    this.details = const {},
    this.resolvedBy,
    this.resolvedAt,
    this.resolution,
  });

  Map<String, dynamic> toMap() => {
    'detectedAt': Timestamp.fromDate(detectedAt),
    'severity': severity.toString().split('.').last,
    'type': type,
    'description': description,
    'affectedLogIds': affectedLogIds,
    'details': details,
    'resolvedBy': resolvedBy,
    'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    'resolution': resolution,
  };

  factory AnomalyDetected.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AnomalyDetected(
      id: doc.id,
      detectedAt: (data['detectedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      severity: _parseSeverity(data['severity']),
      type: data['type'] as String? ?? '',
      description: data['description'] as String? ?? '',
      affectedLogIds: ((data['affectedLogIds'] as List?)?.cast<String>() ?? []),
      details: (data['details'] as Map<String, dynamic>?) ?? {},
      resolvedBy: data['resolvedBy'] as String?,
      resolvedAt: (data['resolvedAt'] as Timestamp?)?.toDate(),
      resolution: data['resolution'] as String?,
    );
  }

  static AnomalySeverity _parseSeverity(dynamic value) {
    if (value == null) return AnomalySeverity.low;
    final str = value.toString().toLowerCase();
    return AnomalySeverity.values.firstWhere(
      (e) => e.toString().split('.').last == str,
      orElse: () => AnomalySeverity.low,
    );
  }
}


class UserActivityStats {
  final String userId;
  final String userName;
  final int totalActions;
  final Map<String, int> actionCounts; 
  final int failedActions;
  final int suspiciousActions;
  final DateTime? lastActionAt;
  final DateTime? firstActionAt;
  final List<String> affectedEntities; 
  final double suspicionScore; 

  UserActivityStats({
    required this.userId,
    required this.userName,
    required this.totalActions,
    required this.actionCounts,
    required this.failedActions,
    required this.suspiciousActions,
    this.lastActionAt,
    this.firstActionAt,
    this.affectedEntities = const [],
    this.suspicionScore = 0.0,
  });

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'userName': userName,
    'totalActions': totalActions,
    'actionCounts': actionCounts,
    'failedActions': failedActions,
    'suspiciousActions': suspiciousActions,
    'lastActionAt': lastActionAt,
    'firstActionAt': firstActionAt,
    'affectedEntities': affectedEntities,
    'suspicionScore': suspicionScore,
  };
}


class AuditStats {
  final int totalLogs;
  final int logsLast24h;
  final int successCount;
  final int failureCount;
  final int suspiciousCount;
  final Map<String, int> actionTypeDistribution;
  final Map<String, int> entityTypeDistribution;
  final int activeUsers;
  final int anomaliesDetected;
  final DateTime generatedAt;

  AuditStats({
    required this.totalLogs,
    required this.logsLast24h,
    required this.successCount,
    required this.failureCount,
    required this.suspiciousCount,
    required this.actionTypeDistribution,
    required this.entityTypeDistribution,
    required this.activeUsers,
    required this.anomaliesDetected,
    required this.generatedAt,
  });
}