import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../services/connection_request_service.dart';
import '../../models/connection_request.dart';
import 'connection_request_details_modal.dart';

class ConnectionRequestsAdminScreen extends StatefulWidget {
  const ConnectionRequestsAdminScreen({super.key});

  @override
  State<ConnectionRequestsAdminScreen> createState() =>
      _ConnectionRequestsAdminScreenState();
}

class _ConnectionRequestsAdminScreenState
    extends State<ConnectionRequestsAdminScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  late final ConnectionRequestService _connectionRequestService;
  final _searchController = TextEditingController();

  String? _selectedStatus;
  String? _selectedServiceType;
  String? _selectedLocalType;

  final List<String> _statuses = [
    'status_received',
    'status_verification',
    'status_approved',
    'status_rejected'
  ];

  final List<String> _serviceTypes = [
    'service_electricity',
    'service_gas',
    'service_both'
  ];
  
  final List<String> _localTypes = [
    'local_housing',
    'local_commerce',
    'local_industry',
    'local_administration'
  ];

  @override
  void initState() {
    super.initState();
    _connectionRequestService = ConnectionRequestService();
    _searchController.addListener(() {
      setState(() {});
    });
  }

  List<ConnectionRequest> _filterRequests(List<ConnectionRequest> allRequests) {
    final searchQuery = _searchController.text.toLowerCase();

    return allRequests.where((request) {
      final matchesSearch = request.fullName.toLowerCase().contains(searchQuery) ||
          request.phone.toLowerCase().contains(searchQuery) ||
          request.cin.toLowerCase().contains(searchQuery);

    final matchesStatus =
    _selectedStatus == null || request.status == _selectedStatus;
      final matchesServiceType = _selectedServiceType == null ||
          request.serviceType == _selectedServiceType?.tr();
      final matchesLocalType =
          _selectedLocalType == null || request.localType == _selectedLocalType?.tr();

      return matchesSearch &&
          matchesStatus &&
          matchesServiceType &&
          matchesLocalType;
    }).toList();
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'status_received':
        return Colors.amber;
      case 'status_verification':
        return Colors.blue;
      case 'status_approved':
        return Colors.green;
      case 'status_rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusEmoji(String status) {
    switch (status) {
      case 'status_received':
        return '📋';
      case 'status_verification':
        return '🔍';
      case 'status_approved':
        return '✅';
      case 'status_rejected':
        return '❌';
      default:
        return '📋';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
    appBar: AppBar(
  backgroundColor: _blueSonelgaz,
  foregroundColor: Colors.white,
  elevation: 0,
  title: Text('screen_title'.tr()),
  automaticallyImplyLeading: false,
  leading: IconButton(
    icon: const Icon(Icons.arrow_back),
    tooltip: 'back'.tr(),
    onPressed: () => Navigator.pop(context),
  ),
),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'search_placeholder'.tr(),
                  prefixIcon:
                      const Icon(Icons.search_outlined, color: _blueSonelgaz),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: Colors.grey.shade300, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _blueSonelgaz, width: 2),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: _blueSonelgaz),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  setState(() {});
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildStatusFilter(),
            ),
            const SizedBox(height: 12),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildServiceTypeFilter(),
            ),
            const SizedBox(height: 12),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildLocalTypeFilter(),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: StreamBuilder<List<ConnectionRequest>>(
                stream: _connectionRequestService.getAllRequestsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(_blueSonelgaz),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    print('ERREUR STREAM DEMANDES: ${snapshot.error}');
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline,
                                size: 64, color: Colors.red.shade300),
                            const SizedBox(height: 16),
                            Text(
                              'error_loading'.tr(),
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final allRequests = snapshot.data ?? [];
                  final filteredRequests = _filterRequests(allRequests);

                  if (filteredRequests.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox_outlined,
                              size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text(
                            'request_empty'.tr(),
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredRequests.length,
                    itemBuilder: (context, index) {
                      final request = filteredRequests[index];
                      return _buildRequestCard(request);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusFilter() {
    final selectedValue = _selectedStatus ?? '';

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          style: _styleSegmentedButton(),
          segments: [
            ButtonSegment(
              value: '',
              label: _buildSegmentLabel('📋', 'filter_all', selectedValue == ''),
            ),
            ..._statuses.map((status) {
              return ButtonSegment(
                value: status,
                label: _buildSegmentLabel(
                  _getStatusEmoji(status),
                  status,
                  selectedValue == status,
                ),
              );
            }),
          ],
          selected: {selectedValue},
          onSelectionChanged: (Set<String> newSelection) {
            setState(() {
              final value = newSelection.first;
              _selectedStatus = value.isEmpty ? null : value;
            });
          },
        ),
      ),
    );
  }

  Widget _buildServiceTypeFilter() {
    final selectedValue = _selectedServiceType ?? '';

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          style: _styleSegmentedButton(),
          segments: [
            ButtonSegment(
              value: '',
              label:
                  _buildSegmentLabel('⚡', 'filter_all', selectedValue == ''),
            ),
            ..._serviceTypes.map((serviceType) {
              return ButtonSegment(
                value: serviceType,
                label: _buildSegmentLabel(
                  null,
                  serviceType,
                  selectedValue == serviceType,
                ),
              );
            }),
          ],
          selected: {selectedValue},
          onSelectionChanged: (Set<String> newSelection) {
            setState(() {
              final value = newSelection.first;
              _selectedServiceType = value.isEmpty ? null : value;
            });
          },
        ),
      ),
    );
  }

  Widget _buildLocalTypeFilter() {
    final selectedValue = _selectedLocalType ?? '';

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          style: _styleSegmentedButton(),
          segments: [
            ButtonSegment(
              value: '',
              label:
                  _buildSegmentLabel('🏠', 'filter_all', selectedValue == ''),
            ),
            ..._localTypes.map((localType) {
              return ButtonSegment(
                value: localType,
                label: _buildSegmentLabel(
                  null,
                  localType,
                  selectedValue == localType,
                ),
              );
            }),
          ],
          selected: {selectedValue},
          onSelectionChanged: (Set<String> newSelection) {
            setState(() {
              final value = newSelection.first;
              _selectedLocalType = value.isEmpty ? null : value;
            });
          },
        ),
      ),
    );
  }

  ButtonStyle _styleSegmentedButton() {
    return ButtonStyle(
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      backgroundColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? _lightBlueBg
            : Colors.white,
      ),
      side: WidgetStateProperty.resolveWith<BorderSide?>(
        (states) => states.contains(WidgetState.selected)
            ? const BorderSide(color: _blueSonelgaz, width: 1.5)
            : BorderSide(color: Colors.grey.shade300),
      ),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? _blueSonelgaz
            : Colors.grey,
      ),
      overlayColor: WidgetStateProperty.all(
        _blueSonelgaz.withValues(alpha: 0.08),
      ),
    );
  }

  Widget _buildSegmentLabel(String? emoji, String text, bool isSelected) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (emoji != null) ...[
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
        ],
        Text(
          text.tr(),
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildRequestCard(ConnectionRequest request) {
    final statusColor = _getStatusColor(request.status);
    final emoji = _getStatusEmoji(request.status);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ConnectionRequestDetailsModal(
              request: request,
              connectionRequestService: _connectionRequestService,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        child: Card(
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            request.fullName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _blueSonelgaz,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'card_cin'.tr(args: [request.cin]),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '$emoji ${request.status.tr()}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'card_phone'.tr(args: [request.phone]),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'card_service'.tr(args: [request.serviceType.tr()]),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'card_local'.tr(args: [request.localType.tr()]),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (request.alreadyConnected)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.orange.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              'card_already_connected'.tr(),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.orange,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'card_created'.tr(args: [
                        DateFormat('dd/MM/yyyy HH:mm').format(request.createdAt)
                      ]),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios,
                        size: 12, color: _blueSonelgaz),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}