import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lottie/lottie.dart';
import '../../../models/audit_log.dart';

class SonelgazColors {
  static const Color blueSonelgaz = Color(0xFF003DA5);
  static const Color orangeSonelgaz = Color(0xFFFF8C00);
  static const Color lightBlueBg = Color(0xFFF0F4FF);
  static const Color darkText = Color(0xFF1F2937);
  static const Color lightText = Color(0xFF6B7280);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color successGreen = Color(0xFF10B981);
  static const Color errorRed = Color(0xFFEF4444);
  static const Color warningOrange = Color(0xFFF59E0B);
}

class LogsTab extends StatefulWidget {
  final List<AuditLog> logs;
  final bool isLoading;
  final int currentPage;
  final int logsPerPage;
  final Function(int) onPageChanged;
  final Function(int) onLogsPerPageChanged;
  final Function(String query, AuditLogStatus? status, bool suspicious, DateTime? dateFrom, DateTime? dateTo) onFilterChanged;
  final Function(String) onViewTimeline;
  final Function(String) onViewUserActivity;

  const LogsTab({
    Key? key,
    required this.logs,
    required this.isLoading,
    required this.currentPage,
    required this.logsPerPage,
    required this.onPageChanged,
    required this.onLogsPerPageChanged,
    required this.onFilterChanged,
    required this.onViewTimeline,
    required this.onViewUserActivity,
  }) : super(key: key);

  @override
  State<LogsTab> createState() => _LogsTabState();
}

class _LogsTabState extends State<LogsTab> with TickerProviderStateMixin {
  late TextEditingController _searchController;
  late AnimationController _entranceController;
  late ScrollController _scrollController;
  bool _showOnlySuspicious = false;
  AuditLogStatus? _selectedStatus;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _entranceController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scrollController = ScrollController();
    _entranceController.forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _entranceController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    widget.onFilterChanged(
      _searchController.text,
      _selectedStatus,
      _showOnlySuspicious,
      _dateFrom,
      _dateTo,
    );
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedStatus = null;
      _showOnlySuspicious = false;
      _dateFrom = null;
      _dateTo = null;
    });
    _applyFilters();
  }

  bool _hasActiveFilters() {
    return _searchController.text.isNotEmpty ||
        _selectedStatus != null ||
        _showOnlySuspicious ||
        _dateFrom != null ||
        _dateTo != null;
  }

  Map<String, int> _countByStatus() {
    final counts = <String, int>{};
    for (var log in widget.logs) {
      final status = log.status == AuditLogStatus.success ? 'success' : 'failure';
      counts[status] = (counts[status] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    if (widget.isLoading && widget.logs.isEmpty) {
      return _buildSkeletonLoading();
    }

    return FadeTransition(
      opacity: _entranceController,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _entranceController, curve: Curves.easeOut)),
        child: Column(
          children: [
            _buildFiltersBar(isMobile),
            Expanded(
              child: widget.logs.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      itemCount: widget.logs.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildLogCard(widget.logs[index]),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFiltersBar(bool isMobile) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: SonelgazColors.borderLight)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) => _applyFilters(),
                  decoration: InputDecoration(
                    hintText: 'searchPlaceholder'.tr(),
                    prefixIcon: const Icon(Icons.search, color: SonelgazColors.blueSonelgaz),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _applyFilters();
                            },
                          )
                        : null,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: SonelgazColors.borderLight),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: SonelgazColors.blueSonelgaz, width: 2),
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: SonelgazColors.lightBlueBg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),

              ],
            ),
          ),
          _buildAdvancedFilters(isMobile),
        ],
      ),
    );
  }

  Widget _buildAdvancedFilters(bool isMobile) {
    final statusCounts = _countByStatus();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SonelgazColors.lightBlueBg,
        border: Border(top: BorderSide(color: SonelgazColors.borderLight)),
      ),  );
  }

  Widget _buildLogCard(AuditLog log) {
    final statusColor = log.status == AuditLogStatus.success ? SonelgazColors.successGreen : SonelgazColors.errorRed;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SonelgazColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          childrenPadding: EdgeInsets.zero,
          collapsedIconColor: SonelgazColors.blueSonelgaz,
          iconColor: SonelgazColors.blueSonelgaz,
          title: _buildTitleRow(log, statusColor),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _formatDate(log.timestamp),
              style: TextStyle(
                fontSize: 12,
                color: SonelgazColors.lightText,
              ),
            ),
          ),
          children: [
            Divider(height: 1, color: SonelgazColors.borderLight),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 16,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDetailSection(
                    'information'.tr(),
                    [
                      _buildDetailRow('id'.tr(), log.id),
                      _buildUserDetailRow('user'.tr(), log.userId),
                      _buildDetailRow('entityType'.tr(), log.entityType.toString().split('.').last),
                      _buildDetailRow('entityId'.tr(), log.entityId),
                    ],
                  ),
                 
                  if (log.changesSummary.isNotEmpty)
                    _buildDetailSection('changes'.tr(), [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: SonelgazColors.lightBlueBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: SonelgazColors.borderLight),
                        ),
                        child: Text(
                          log.changesSummary,
                          style: const TextStyle(fontSize: 12, height: 1.5),
                        ),
                      ),
                    ]),
                  if (log.redactedFields.isNotEmpty)
                    _buildDetailSection('redactedFields'.tr(), [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: log.redactedFields
                            .map((field) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: SonelgazColors.warningOrange.withOpacity(0.1),
                                border: Border.all(color: SonelgazColors.warningOrange),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                field,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: SonelgazColors.darkText,
                                ),
                              ),
                            ))
                            .toList(),
                      ),
                    ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleRow(AuditLog log, Color statusColor) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                log.entityName,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: SonelgazColors.darkText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
       
      
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.15),
            border: Border.all(color: statusColor),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            log.status.toString().split('.').last.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SonelgazColors.darkText,
            letterSpacing: 0.3,
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: SonelgazColors.lightBlueBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: SonelgazColors.borderLight),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            spacing: 10,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: SonelgazColors.lightText,
            ),
          ),
        ),
        Expanded(
          child: SelectableText(
            value,
            style: const TextStyle(
              fontSize: 11,
              color: SonelgazColors.darkText,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUserDetailRow(String label, String userId) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: SonelgazColors.lightText,
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<String>(
            future: _getUserName(userId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Text(
                  'Chargement...',
                  style: TextStyle(
                    fontSize: 11,
                    color: SonelgazColors.lightText,
                    fontFamily: 'monospace',
                    fontStyle: FontStyle.italic,
                  ),
                );
              }
              
              final userName = snapshot.data ?? userId;
              final displayText = userName != userId 
                  ? '$userName ($userId)'
                  : userId;
              
              return SelectableText(
                displayText,
                style: const TextStyle(
                  fontSize: 11,
                  color: SonelgazColors.darkText,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w500,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 200,
              height: 200,
              child: Lottie.asset('assets/animation/empty.json'),
            ),
            const SizedBox(height: 20),
            Text(
              'noResults'.tr(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: SonelgazColors.darkText,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'tryAdjustingFilters'.tr(),
              style: const TextStyle(
                color: SonelgazColors.lightText,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonLoading() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        spacing: 12,
        children: List.generate(
          5,
          (_) => Container(
            height: 110,
            decoration: BoxDecoration(
              color: SonelgazColors.borderLight,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy HH,mm,ss').format(date);
  }

  Future<String> _getUserName(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      if (doc.exists && doc.data() != null) {
        return doc.data()!['name'] ?? userId;
      }
      return userId;
    } catch (e) {
      return userId;
    }
  }
}