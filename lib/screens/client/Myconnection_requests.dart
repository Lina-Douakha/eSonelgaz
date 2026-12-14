import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/connection_request.dart';
import '../../services/connection_request_service.dart';



class MyConnectionRequestsScreen extends StatefulWidget {
  const MyConnectionRequestsScreen({Key? key}) : super(key: key);

  @override
  State<MyConnectionRequestsScreen> createState() =>
      _MyConnectionRequestsScreenState();
}

class _MyConnectionRequestsScreenState
    extends State<MyConnectionRequestsScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final ConnectionRequestService _service = ConnectionRequestService();

  
  
  
  
  Stream<List<ConnectionRequest>> _userRequestsStream() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return Stream.value([]);

    return FirebaseFirestore.instance
        .collection('connection_requests')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final requests = snap.docs
          .map((d) => ConnectionRequest.fromMap(
              d.id, d.data() as Map<String, dynamic>))
          .toList();
      requests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return requests;
    });
  }

  

  Color _statusColor(String status) {
    switch (status) {
      case 'Dossier reçu':
        return Colors.blueGrey;
      case 'En cours de vérification':
        return Colors.orange;
      case 'Validé':
      case 'Approuvé':
        return Colors.green;
      case 'Rejeté':
      case 'Refusé':
        return Colors.red;
      case 'Raccordement effectué':
      case 'Terminé':
        return Colors.teal;
      default:
        return _blueSonelgaz;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'Dossier reçu':
        return Icons.mark_email_read_outlined;
      case 'En cours de vérification':
        return Icons.hourglass_top_outlined;
      case 'Validé':
      case 'Approuvé':
        return Icons.check_circle_outline;
      case 'Rejeté':
      case 'Refusé':
        return Icons.cancel_outlined;
      case 'Raccordement effectué':
      case 'Terminé':
        return Icons.done_all;
      default:
        return Icons.info_outline;
    }
  }

  IconData _serviceIcon(String serviceType) {
    switch (serviceType) {
      case 'service_electricity':
        return Icons.bolt;
      case 'service_gas':
        return Icons.local_fire_department_outlined;
      case 'service_both':
        return Icons.electrical_services;
      default:
        return Icons.build_outlined;
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy - HH:mm').format(date);
  }

  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBlueBg,
      appBar: AppBar(
        title: Text('my_connections_requests'.tr()),
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<List<ConnectionRequest>>(
        stream: _userRequestsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _blueSonelgaz),
            );
          }

          if (snapshot.hasError) {
            return _buildMessage(
              icon: Icons.error_outline,
              color: Colors.red,
              text: 'error_occurred'.tr(),
            );
          }

          final requests = snapshot.data ?? [];

          if (requests.isEmpty) {
            return _buildMessage(
              icon: Icons.inbox_outlined,
              color: Colors.grey,
              text: 'no_connection_requests'.tr(),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              return _requestCard(request);
            },
          );
        },
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: color.withOpacity(0.6)),
          const SizedBox(height: 12),
          Text(
            text,
            style: TextStyle(fontSize: 15, color: Colors.grey.shade700),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  

  Widget _requestCard(ConnectionRequest request) {
    final statusColor = _statusColor(request.status);
    final isUnseen = !request.statusSeen;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isUnseen
            ? Border.all(color: _blueSonelgaz, width: 2)
            : Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: isUnseen
                ? _blueSonelgaz.withOpacity(0.15)
                : Colors.grey.withOpacity(0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showRequestDetails(request),
          child: Stack(
            children: [
              if (isUnseen)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        bottomLeft: Radius.circular(12),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _blueSonelgaz.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _serviceIcon(request.serviceType),
                            size: 20,
                            color: _blueSonelgaz,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ID: ${request.id}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _blueSonelgaz,
                                ),
                              ),
                              Text(
                                request.serviceType.tr(),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _statusBadge(request.status, statusColor),
                      ],
                    ),
                    const Divider(height: 20),
                    _infoRow(Icons.person_outline, request.fullName),
                    const SizedBox(height: 6),
                    _infoRow(Icons.location_on_outlined, request.address),
                    const SizedBox(height: 6),
                    _infoRow(Icons.phone_outlined, request.phone),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.calendar_today_outlined,
                            size: 14, color: Colors.grey.shade500),
                        const SizedBox(width: 6),
                        Text(
                          _formatDate(request.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        const Spacer(),
                        Icon(Icons.attach_file,
                            size: 14, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          '${request.documents.length}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_statusIcon(status), size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade500),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  

  void _showRequestDetails(ConnectionRequest request) async {
    final statusColor = _statusColor(request.status);

    if (!request.statusSeen) {
      await _service.markRequestAsSeen(request.id);
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(_serviceIcon(request.serviceType),
                            color: _blueSonelgaz),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            request.serviceType.tr(),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: _blueSonelgaz,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _statusBadge(request.status, statusColor),
                    const SizedBox(height: 16),
                    _detailRow('full_name'.tr(), request.fullName),
                    _detailRow('phone'.tr(), request.phone),
                    _detailRow('cin'.tr(), request.cin),
                    _detailRow('address'.tr(), request.address),
                    _detailRow('local_type'.tr(), request.localType.tr()),
                    _detailRow(
                      'already_connected'.tr(),
                      request.alreadyConnected ? 'yes'.tr() : 'no'.tr(),
                    ),
                    _detailRow(
                      'request_date'.tr(),
                      _formatDate(request.createdAt),
                    ),
                    if (request.statusChangedAt != null)
                      _detailRow(
                        'status_changed_date'.tr(),
                        _formatDate(request.statusChangedAt!),
                      ),
                    if (request.notes != null && request.notes!.isNotEmpty)
                      _detailRow('additional_notes'.tr(), request.notes!),
                    const SizedBox(height: 8),
                    Text(
                      'attached_documents'.tr(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _blueSonelgaz,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...request.documents.map((doc) {
                      final url = request.documentUrls[doc];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Icon(
                              url != null
                                  ? Icons.check_circle_outline
                                  : Icons.remove_circle_outline,
                              size: 16,
                              color: url != null ? Colors.green : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                doc.tr(),
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
        ],
      ),
    );
  }
}