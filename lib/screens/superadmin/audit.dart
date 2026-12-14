import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'dart:async';
import '../../models/audit_log.dart';
import '../../services/audit_service.dart';
import 'tabs/overview_tab.dart';
import 'tabs/logs_tab.dart';
import 'tabs/export_tab.dart';


class SonelgazColors {
  static const Color blueSonelgaz = Color(0xFF003DA5);
  static const Color orangeSonelgaz = Color(0xFFFF8C00);
  static const Color lightBlueBg = Color(0xFFF0F4FF);
  static const Color darkText = Color(0xFF1F2937);
  static const Color lightText = Color(0xFF6B7280);
  static const Color borderLight = Color(0xFFE5E7EB);
}


class SuperAdminAuditPage extends StatefulWidget {
  final String superAdminId;

  const SuperAdminAuditPage({
    Key? key,
    required this.superAdminId,
  }) : super(key: key);

  @override
  State<SuperAdminAuditPage> createState() => _SuperAdminAuditPageState();
}

class _SuperAdminAuditPageState extends State<SuperAdminAuditPage>
    with TickerProviderStateMixin {
  
  late final AuditService _auditService = AuditService();
  late TabController _tabController;
  late AnimationController _refreshController;

  
  AuditActionType? _selectedActionType;
  AuditEntityType? _selectedEntityType;
  Set<String> _selectedUserIds = {};
  AuditLogStatus? _selectedStatus;
  bool _showOnlySuspicious = false;
  DateTime? _dateFrom;
  DateTime? _dateTo;
  String _searchQuery = '';

  
  List<AuditLog> _logs = [];
  List<AnomalyDetected> _anomalies = [];
  AuditStats? _stats;
  bool _isLoading = true;
  int _currentPage = 0;
  int _logsPerPage = 50;
  bool _isRefreshing = false;

  
  Set<String> _selectedExportColumns = {
    'id', 'timestamp', 'userId', 'actionType', 'entityType',
    'entityId', 'status', 'isSuspicious'
  };

  
  Timer? _refreshTimer;
  int _criticalAnomaliesCount = 0;
  List<AnomalyDetected> _recentAnomalies = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
    _refreshController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _loadInitialData();

    _refreshTimer = Timer.periodic(Duration(seconds: 30), (_) {
      if (mounted) {
        _refreshData();
        _checkForCriticalAnomalies();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _refreshController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshData() async {
    setState(() => _isRefreshing = true);
    _refreshController.repeat();
    await _loadInitialData();
    _refreshController.stop();
    if (mounted) setState(() => _isRefreshing = false);
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;

    try {
      setState(() => _isLoading = true);

      final stats = await _auditService.getAuditStats();
      final anomalies = await _auditService.getUnresolvedAnomalies();

      final logs = await _auditService.getLogs(
        limit: _logsPerPage,
        offset: _currentPage * _logsPerPage,
        actionType: _selectedActionType,
        entityType: _selectedEntityType,
        userId: _selectedUserIds.isEmpty ? null : _selectedUserIds.first,
        status: _selectedStatus,
        suspicious: _showOnlySuspicious,
        dateFrom: _dateFrom,
        dateTo: _dateTo,
        searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
      );

      if (mounted) {
        setState(() {
          _stats = stats;
          _anomalies = anomalies;
          _logs = logs;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Erreur chargement données, $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _checkForCriticalAnomalies() async {
    try {
      final critical = await _auditService.getCriticalAnomalies();
      if (mounted) {
        setState(() {
          _criticalAnomaliesCount = critical.length;
          _recentAnomalies = critical.take(5).toList();
        });
      }
    } catch (e) {
      debugPrint('Erreur vérification anomalies, $e');
    }
  }

  Future<void> _loadEntityTimeline(String entityId) async {
    try {
      await _auditService.getEntityTimeline(entityId);
      setState(() {
      });
    } catch (e) {
      debugPrint('Erreur chargement timeline, $e');
    }
  }

  Future<void> _loadUserActivity(String userId) async {
    try {
      await _auditService.getUserStats(userId);
      setState(() {
      });
    } catch (e) {
      debugPrint('Erreur chargement activité utilisateur, $e');
    }
  }
   @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: SonelgazColors.blueSonelgaz,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'titlelog'.tr(),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          
          ],
        ),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(
            _criticalAnomaliesCount > 0 ? 96 : 48,
          ),
          child: Column(
            children: [
              if (_criticalAnomaliesCount > 0)
                _buildCriticalAnomaliesBar(),
              Container(
                color: SonelgazColors.blueSonelgaz,
                child: TabBar(
                  controller: _tabController,
                  isScrollable: false,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white70,
                  indicatorColor: SonelgazColors.orangeSonelgaz,
                  indicatorWeight: 3,
                  tabs: [
                    Tab(text: 'overview'.tr()),
                    Tab(text: 'logs'.tr()),
                    Tab(text: 'export'.tr()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: _isLoading && _logs.isEmpty
          ? _buildLoadingState()
          : TabBarView(
              controller: _tabController,
              children: [
                OverviewTab(
                  stats: _stats,
                  anomalies: _anomalies,
                  recentAnomalies: _recentAnomalies,
                  isRefreshing: _isRefreshing,
                  onRefresh: _refreshData,
                  onViewAnomalies: () => _tabController.animateTo(4),
                ),
                LogsTab(
                  logs: _logs,
                  isLoading: _isLoading,
                  currentPage: _currentPage,
                  logsPerPage: _logsPerPage,
                  onPageChanged: (newPage) {
                    setState(() => _currentPage = newPage);
                    _loadInitialData();
                  },
                  onLogsPerPageChanged: (newValue) {
                    setState(() {
                      _logsPerPage = newValue;
                      _currentPage = 0;
                    });
                    _loadInitialData();
                  },
                  onFilterChanged: (query, status, suspicious, dateFrom, dateTo) {
                    setState(() {
                      _searchQuery = query;
                      _selectedStatus = status;
                      _showOnlySuspicious = suspicious;
                      _dateFrom = dateFrom;
                      _dateTo = dateTo;
                      _currentPage = 0;
                    });
                    _loadInitialData();
                  },
                  onViewTimeline: (entityId) {
                    _tabController.animateTo(2);
                    _loadEntityTimeline(entityId);
                  },
                  onViewUserActivity: (userId) {
                    _tabController.animateTo(3);
                    _loadUserActivity(userId);
                  },
                ),
               ExportTab(
  logs: _logs,
),
              ],
            ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(SonelgazColors.blueSonelgaz),
          ),
          SizedBox(height: 16),
          Text('loading'.tr()),
        ],
      ),
    );
  }

  Widget _buildCriticalAnomaliesBar() {
    return Container(
      color: Color(0xFFFFEFEF),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.warning_rounded, color: Color(0xFFDC2626)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'criticalAlert'.tr(),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFDC2626),
                    fontSize: 13,
                  ),
                ),
                Text(
                  '$_criticalAnomaliesCount ' + 'criticalCount'.tr(),
                  style: TextStyle(
                    color: Color(0xFFF87171),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _tabController.animateTo(4),
            child: Text('view'.tr()),
          ),
        ],
      ),
    );
  }

}