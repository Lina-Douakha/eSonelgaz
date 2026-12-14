import 'package:cloud_firestore/cloud_firestore.dart';

class ConnectionRequest {
  final String id;
  final String userId;
  final String fullName;
  final String phone;
  final String cin;
  final String address;
  final String serviceType;   
  final String localType;     
  final bool alreadyConnected;
  final List<String> documents;
  
  final Map<String, String> documentUrls;
  final String? notes;
  final String status;        
  final DateTime createdAt;
  final bool statusSeen;       
  final DateTime? statusChangedAt; 

  ConnectionRequest({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.phone,
    required this.cin,
    required this.address,
    required this.serviceType,
    required this.localType,
    required this.alreadyConnected,
    required this.documents,
    required this.status,
    required this.createdAt,
    this.documentUrls = const {},
    this.notes,
    this.statusSeen = true,
    this.statusChangedAt,
  });

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'fullName': fullName,
        'phone': phone,
        'cin': cin,
        'address': address,
        'serviceType': serviceType,
        'localType': localType,
        'alreadyConnected': alreadyConnected,
        'documents': documents,
        'documentUrls': documentUrls,
        'notes': notes,
        'status': status,
        'createdAt': Timestamp.fromDate(createdAt),
        'statusSeen': statusSeen,
        'statusChangedAt': statusChangedAt != null
            ? Timestamp.fromDate(statusChangedAt!)
            : null,
      };

  
  
  
  Map<String, dynamic> toUpdateMap() => {
        'notes': notes,
        'status': status,
        'documentUrls': documentUrls,
        'statusSeen': false,
        'statusChangedAt': Timestamp.now(),
      };

  factory ConnectionRequest.fromMap(String id, Map<String, dynamic> map) {
    return ConnectionRequest(
      id: id,
      userId: map['userId'] ?? '',
      fullName: map['fullName'] ?? '',
      phone: map['phone'] ?? '',
      cin: map['cin'] ?? '',
      address: map['address'] ?? '',
      serviceType: map['serviceType'] ?? '',
      localType: map['localType'] ?? '',
      alreadyConnected: map['alreadyConnected'] ?? false,
      documents: List<String>.from(map['documents'] ?? []),
      documentUrls: Map<String, String>.from(map['documentUrls'] ?? {}),
      notes: map['notes'],
      status: map['status'] ?? 'Dossier reçu',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      statusSeen: map['statusSeen'] ?? true,
      statusChangedAt: (map['statusChangedAt'] as Timestamp?)?.toDate(),
    );
  }

  
  ConnectionRequest copyWith({
    String? notes,
    String? status,
    Map<String, String>? documentUrls,
    bool? statusSeen,
    DateTime? statusChangedAt,
  }) {
    return ConnectionRequest(
      id: id,
      userId: userId,
      fullName: fullName,
      phone: phone,
      cin: cin,
      address: address,
      serviceType: serviceType,
      localType: localType,
      alreadyConnected: alreadyConnected,
      documents: documents,
      documentUrls: documentUrls ?? this.documentUrls,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt,
      statusSeen: statusSeen ?? this.statusSeen,
      statusChangedAt: statusChangedAt ?? this.statusChangedAt,
    );
  }
}