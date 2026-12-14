import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/connection_request_service.dart';
import '../../models/connection_request.dart';

class ConnectionRequestDetailsModal extends StatefulWidget {
  final ConnectionRequest request;
  final ConnectionRequestService connectionRequestService;

  const ConnectionRequestDetailsModal({
    super.key,
    required this.request,
    required this.connectionRequestService,
  });

  @override
  State<ConnectionRequestDetailsModal> createState() =>
      _ConnectionRequestDetailsModalState();
}

class _ConnectionRequestDetailsModalState
    extends State<ConnectionRequestDetailsModal> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  late String _selectedStatus;
  late TextEditingController _notesController;
  bool _isLoading = false;

  late final Map<String, StatusInfo> _statusMap;
  
  

  @override
  void initState() {
    super.initState();
    
    
    _selectedStatus = widget.request.status;
    _notesController = TextEditingController(text: widget.request.notes ?? '');
_statusMap = {
  'status_received': StatusInfo(
    key: 'status_received',
    label: 'status_received',
    color: Colors.amber,
    firebaseValue: 'status_received',
  ),
  'status_verification': StatusInfo(
    key: 'status_verification',
    label: 'status_verification',
    color: Colors.blue,
    firebaseValue: 'status_verification',
  ),
  'status_approved': StatusInfo(
    key: 'status_approved',
    label: 'status_approved',
    color: Colors.green,
    firebaseValue: 'status_approved',
  ),
  'status_rejected': StatusInfo(
    key: 'status_rejected',
    label: 'status_rejected',
    color: Colors.red,
    firebaseValue: 'status_rejected',
  ),
}; }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  StatusInfo? _getStatusInfo(String statusValue) {
    
    return _statusMap.values.firstWhere(
      (info) => info.firebaseValue == statusValue,
      orElse: () => StatusInfo(
        key: 'unknown',
        label: statusValue,
        color: Colors.grey,
        firebaseValue: statusValue,
      ),
    );
  }

  Future<void> _updateRequest() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final updatedRequest = ConnectionRequest(
        id: widget.request.id,
        userId: widget.request.userId,
        fullName: widget.request.fullName,
        phone: widget.request.phone,
        cin: widget.request.cin,
        address: widget.request.address,
        serviceType: widget.request.serviceType,
        localType: widget.request.localType,
        alreadyConnected: widget.request.alreadyConnected,
        documents: widget.request.documents,
        documentUrls: widget.request.documentUrls,
        status: _selectedStatus, 
        notes: _notesController.text.isEmpty ? null : _notesController.text,
        createdAt: widget.request.createdAt,
      );

      await widget.connectionRequestService.updateRequest(updatedRequest);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('success_update'.tr()),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('error'.tr(args: [e.toString()])),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteRequest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('delete_title'.tr()),
        content: Text('delete_confirmation'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'delete'.tr(),
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await widget.connectionRequestService.deleteRequest(widget.request.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('deleted'.tr()),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );

      Navigator.pop(context);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('error'.tr(args: [e.toString()])),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _downloadDocument(String url) async {
    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('open_link_error'.tr()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('error'.tr(args: [e.toString()])),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _getStatusInfo(_selectedStatus);

    return Scaffold(
      appBar: AppBar(
  backgroundColor: _blueSonelgaz,
  foregroundColor: Colors.white,
  elevation: 0,
  title: Text('details_title'.tr()),
  automaticallyImplyLeading: false,
  leading: IconButton(
    icon: const Icon(Icons.arrow_back),
    tooltip: 'back'.tr(),
    onPressed: () => Navigator.pop(context),
  ),
),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'personal_info'.tr(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _blueSonelgaz,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(
                          '👤', 'full_name'.tr(), widget.request.fullName),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                          '📞', 'phone'.tr(), widget.request.phone),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                          '🆔', 'cin'.tr(), widget.request.cin),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                          '📍', 'address'.tr(), widget.request.address),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'request_details'.tr(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _blueSonelgaz,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(
                          '⚡',
                          'service_type'.tr(),
                          widget.request.serviceType),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                          '🏢',
                          'local_type'.tr(),
                          widget.request.localType),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                          '✓',
                          'already_connected'.tr(),
                          widget.request.alreadyConnected
                              ? 'yes'.tr()
                              : 'no'.tr()),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                          '📅',
                          'created_date'.tr(),
                          DateFormat('dd/MM/yyyy HH:mm')
                              .format(widget.request.createdAt)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              
              Text(
                'status'.tr(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _blueSonelgaz,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statusMap.entries.map((entry) {
                    final statusInfo = entry.value;
                    final isSelected =
                        _selectedStatus == statusInfo.firebaseValue;
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _buildStatusCard(
                        statusInfo: statusInfo,
                        isSelected: isSelected,
                        onTap: () {
                          setState(() {
                            _selectedStatus = statusInfo.firebaseValue;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              
              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'notes'.tr(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _blueSonelgaz,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notesController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'enter_notes'.tr(),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: Colors.grey.shade300,
                              width: 1,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: Colors.grey.shade300,
                              width: 1,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: _blueSonelgaz,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              
              if (widget.request.documentUrls.isNotEmpty)
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade200, width: 1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'attached_documents'.tr(),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _blueSonelgaz,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...widget.request.documentUrls.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              child: InkWell(
                                onTap: () => _downloadDocument(entry.value),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _lightBlueBg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              entry.key,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: _blueSonelgaz,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'click_to_download'.tr(),
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.download_outlined,
                                        color: _blueSonelgaz,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                  ),
                ),
              if (widget.request.documentUrls.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'no_documents'.tr(),
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _updateRequest,
                      icon: const Icon(Icons.save_outlined),
                      label: Text('save'.tr()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _blueSonelgaz,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _deleteRequest,
                    icon: const Icon(Icons.delete_outline),
                    label: Text('delete'.tr()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade400,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard({
    required StatusInfo statusInfo,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: 130,
        height: 60,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? statusInfo.color.withValues(alpha: 0.15)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? statusInfo.color : Colors.grey.shade300,
            width: isSelected ? 2 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: statusInfo.color.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : [],
        ),
        child: Center(
          child: Text(
            statusInfo.label.tr(),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              color: isSelected ? statusInfo.color : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String emoji, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ],
    );
  }
}


class StatusInfo {
  final String key;
  final String label;
  final Color color;
  final String firebaseValue; 

  StatusInfo({
    required this.key,
    required this.label,
    required this.color,
    required this.firebaseValue,
  });
}