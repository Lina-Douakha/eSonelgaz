import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/complaint.dart';
import '../../models/app_user.dart';
import '../../models/announcement.dart';
import '../../models/connection_request.dart';

class AdminStatsScreen extends StatefulWidget {
  const AdminStatsScreen({Key? key}) : super(key: key);

  @override
  State<AdminStatsScreen> createState() => _AdminStatsScreenState();
}

class _AdminStatsScreenState extends State<AdminStatsScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late Future<AdminStats> _statsFuture;

  String _selectedPeriod = '30';
  DateTime _startDate = DateTime.now().subtract(Duration(days: 30));
  DateTime _endDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadAllStats();
  }

  Future<AdminStats> _loadAllStats() async {
    try {
      final usersSnap = await _firestore.collection('users').get();
      final complaintsSnap = await _firestore.collection('reclamations').get();
      final announcementsSnap = await _firestore.collection('announcements').get();
      final connectionsSnap = await _firestore.collection('connection_requests').get();

      final users = usersSnap.docs.map((d) => AppUser.fromFirestore(d)).toList();
      final complaints = complaintsSnap.docs
          .map((d) {
            try {
              return Complaint.fromMap(d.data());
            } catch (e) {
              return null;
            }
          })
          .whereType<Complaint>()
          .toList();

      final announcements = announcementsSnap.docs
          .map((d) => Announcement.fromFirestore(d))
          .toList();

      final connections = connectionsSnap.docs
          .map((d) => ConnectionRequest.fromMap(d.id, d.data()))
          .toList();

      return AdminStats(
        users: users,
        complaints: complaints,
        announcements: announcements,
        connections: connections,
      );
    } catch (e) {
      print('Erreur chargement stats: $e');
      rethrow;
    }
  }

  void _rafraichir() {
    if (!mounted) return;
    setState(() {
      _statsFuture = _loadAllStats();
    });
  }

  void _changePeriod(String period) {
    setState(() {
      _selectedPeriod = period;
      if (period == '7') {
        _startDate = DateTime.now().subtract(Duration(days: 7));
      } else if (period == '30') {
        _startDate = DateTime.now().subtract(Duration(days: 30));
      } else if (period == '90') {
        _startDate = DateTime.now().subtract(Duration(days: 90));
      } else if (period == '365') {
        _startDate = DateTime.now().subtract(Duration(days: 365));
      }
      _endDate = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        title: Text('stats_detailed_title'.tr()),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'stats_refresh'.tr(),
            onPressed: _rafraichir,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: FutureBuilder<AdminStats>(
          future: _statsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(_blueSonelgaz)),
              );
            }

            if (snapshot.hasError) {
              return Center(child: Text('stats_error'.tr(args: [snapshot.error.toString()])));
            }

            final stats = snapshot.data!;

            return RefreshIndicator(
              color: _blueSonelgaz,
              onRefresh: () async => _rafraichir(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTimePeriodFilter(),
                    const SizedBox(height: 20),
                    _buildAlertCards(stats),
                    const SizedBox(height: 24),
                    Text(
                      'stats_overview_title'.tr(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _blueSonelgaz,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildKPIGrid(context, stats),
                    const SizedBox(height: 24),
                    _buildLineChart(stats),
                    const SizedBox(height: 24),
                    Text(
                      'stats_by_type'.tr(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _blueSonelgaz,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildBarChart(stats),
                    const SizedBox(height: 24),
                    Text(
                      'stats_detailed_section'.tr(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _blueSonelgaz,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildSectionCard(
                      title: 'stats_kpi_users'.tr(),
                      subtitle: 'stats_users_total'.tr(args: [stats.users.length.toString()]),
                      icon: Icons.people,
                      color: Colors.blue,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UserStatsDetailScreen(stats: stats),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildSectionCard(
                      title: 'stats_kpi_complaints'.tr(),
                      subtitle: 'stats_users_total'.tr(args: [stats.complaints.length.toString()]),
                      icon: Icons.assignment,
                      color: Colors.orange,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ComplaintStatsDetailScreen(stats: stats),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildSectionCard(
                      title: 'stats_kpi_connection_requests'.tr(),
                      subtitle: 'stats_users_total'.tr(args: [stats.connections.length.toString()]),
                      icon: Icons.electrical_services,
                      color: Colors.purple,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ConnectionStatsDetailScreen(stats: stats),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildSectionCard(
                      title: 'stats_kpi_announcements'.tr(),
                      subtitle: 'stats_users_total'.tr(args: [stats.announcements.length.toString()]),
                      icon: Icons.campaign,
                      color: Colors.green,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AnnouncementStatsDetailScreen(stats: stats),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'stats_recent_activity'.tr(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _blueSonelgaz,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildActivityFeed(stats),
                    const SizedBox(height: 24),
                    Text(
                      'stats_table_title'.tr(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _blueSonelgaz,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildComplaintsTable(stats),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTimePeriodFilter() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('stats_period'.tr(), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildPeriodButtonMain('stats_period_7days'.tr(), '7'),
                const SizedBox(width: 8),
                _buildPeriodButtonMain('stats_period_30days'.tr(), '30'),
                const SizedBox(width: 8),
                _buildPeriodButtonMain('stats_period_90days'.tr(), '90'),
                const SizedBox(width: 8),
                _buildPeriodButtonMain('stats_period_1year'.tr(), '365'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'stats_from_to'.tr(args: [
              '${_startDate.day}/${_startDate.month}/${_startDate.year}',
              '${_endDate.day}/${_endDate.month}/${_endDate.year}',
            ]),
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodButtonMain(String label, String value) {
    final isSelected = _selectedPeriod == value;
    return ElevatedButton(
      onPressed: () => _changePeriod(value),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? _blueSonelgaz : Colors.grey.shade300,
        foregroundColor: isSelected ? Colors.white : Colors.black,
      ),
      child: Text(label),
    );
  }

  Widget _buildAlertCards(AdminStats stats) {
    print('=== DEBUG _buildAlertCards ===');
    print('Total complaints: ${stats.complaints.length}');

    print('Tous les statuts: ${stats.complaints.map((c) => c.status).toList()}');

    final pendingComplaints = stats.complaints.where((c) => c.status == 'Attente').length;
    print('Pending count: $pendingComplaints');

    final blockedUsers = stats.users.where((u) => u.isBlocked).length;
    print('Blocked users: $blockedUsers');

    final pendingConnections = stats.connections.where((c) => c.status == 'Dossier reçu').length;
    print('Pending connections: $pendingConnections');

    final resolvedComplaints = stats.complaints.where((c) => c.status == 'Résolue').length;
    print('Resolved count: $resolvedComplaints');

    final totalComplaints = stats.complaints.length;
    final resolutionRate = totalComplaints > 0 ? ((resolvedComplaints / totalComplaints) * 100).toStringAsFixed(0) : '0';
    print('Resolution rate: $resolutionRate%');
    print('=== FIN DEBUG ===\n');

    final alerts = <Map<String, dynamic>>[
      if (pendingComplaints > 50)
        {
          'title': 'stats_alerts_pending_complaints'.tr(),
          'value': '$pendingComplaints',
          'subtitle': 'stats_alerts_to_process'.tr(),
          'icon': Icons.warning,
          'color': Colors.red,
        },
      if (blockedUsers > 10)
        {
          'title': 'stats_alerts_blocked_users'.tr(),
          'value': '$blockedUsers',
          'subtitle': 'stats_alerts_to_verify'.tr(),
          'icon': Icons.block,
          'color': Colors.orange,
        },
      if (pendingConnections > 100)
        {
          'title': 'stats_alerts_pending_connections'.tr(),
          'value': '$pendingConnections',
          'subtitle': 'stats_alerts_to_process'.tr(),
          'icon': Icons.electrical_services,
          'color': Colors.amber,
        },
      {
        'title': 'stats_alerts_resolution_rate'.tr(),
        'value': '$resolutionRate%',
        'subtitle': 'stats_alerts_of_complaints'.tr(),
        'icon': Icons.check_circle,
        'color': Colors.green,
      },
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: alerts.map((alert) {
          return Container(
            width: 280,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: alert['color'] as Color, width: 2),
              boxShadow: [
                BoxShadow(
                  color: (alert['color'] as Color).withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(alert['icon'] as IconData, color: alert['color'] as Color, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(alert['title'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(alert['value'] as String, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: alert['color'] as Color)),
                const SizedBox(height: 4),
                Text(alert['subtitle'] as String, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildKPIGrid(BuildContext context, AdminStats stats) {
    final kpis = [
      _KPIItem('stats_kpi_users'.tr(), stats.users.length, Icons.people, Colors.blue, '+8%'),
      _KPIItem('stats_kpi_complaints'.tr(), stats.complaints.length, Icons.assignment, Colors.orange, '+15%'),
      _KPIItem('stats_kpi_announcements'.tr(), stats.announcements.length, Icons.campaign, Colors.green, '+3%'),
      _KPIItem('stats_kpi_requests'.tr(), stats.connections.length, Icons.electrical_services, Colors.purple, '+22%'),
    ];

    return SizedBox(
      height: MediaQuery.of(context).size.width > 600 ? 200 : 180,
      child: GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: kpis.map((kpi) => _buildKPICard(title: kpi.title, count: kpi.count, icon: kpi.icon, color: kpi.color, variation: kpi.variation)).toList(),
      ),
    );
  }

  Widget _buildKPICard({required String title, required int count, required IconData icon, required Color color, required String variation}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('$count', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF003DA5)), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(width: 6),
              Text(variation, style: const TextStyle(fontSize: 10, color: Colors.green, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          Flexible(
            child: Text(title, style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w500), maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _buildLineChart(AdminStats stats) {
    bool _showComplaints = true;
    bool _showConnections = true;

    return StatefulBuilder(
      builder: (context, setState) {
        final monthlyData = _generateMonthlyDataForPeriod(stats.complaints, stats.connections, 12);
        final complaintSpots = monthlyData['complaints'] as List<FlSpot>? ?? [];
        final connectionSpots = monthlyData['connections'] as List<FlSpot>? ?? [];
        final complaintStats = _calculateStats(complaintSpots);
        final connectionStats = _calculateStats(connectionSpots);

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('stats_monthly_evolution'.tr(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF003DA5))),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('مفتاح الرسم', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF003DA5))),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _showComplaints = !_showComplaints),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _showComplaints ? Colors.orange.withOpacity(0.1) : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: _showComplaints ? Colors.orange : Colors.grey.shade300, width: 2),
                              ),
                              child: Row(
                                children: [
                                  Container(width: 16, height: 16, decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(3))),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('stats_kpi_complaints'.tr(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                        Text('مجموع, ${complaintSpots.fold<int>(0, (sum, spot) => sum + spot.y.toInt())}', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                                      ],
                                    ),
                                  ),
                                  Icon(_showComplaints ? Icons.visibility : Icons.visibility_off, size: 16, color: Colors.orange),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _showConnections = !_showConnections),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _showConnections ? Colors.purple.withOpacity(0.1) : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: _showConnections ? Colors.purple : Colors.grey.shade300, width: 2),
                              ),
                              child: Row(
                                children: [
                                  Container(width: 16, height: 16, decoration: BoxDecoration(color: Colors.purple, borderRadius: BorderRadius.circular(3))),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('stats_kpi_requests'.tr(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                        Text('مجموع, ${connectionSpots.fold<int>(0, (sum, spot) => sum + spot.y.toInt())}', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                                      ],
                                    ),
                                  ),
                                  Icon(_showConnections ? Icons.visibility : Icons.visibility_off, size: 16, color: Colors.purple),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('* اضغط على أي عنصر في المفتاح لإظهار أو إخفاء البيانات', style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Colors.grey.shade500)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 320,
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: true,
                      horizontalInterval: 5,
                      getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1),
                      getDrawingVerticalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          getTitlesWidget: (value, meta) => _buildMonthLabel(value.toInt(), 12),
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 5,
                          getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
                        ),
                      ),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: true, border: Border(bottom: BorderSide(color: Colors.grey.shade300, width: 1.5), left: BorderSide(color: Colors.grey.shade300, width: 1.5))),
                    lineBarsData: [
                      if (_showComplaints)
                        LineChartBarData(
                          spots: complaintSpots,
                          isCurved: true,
                          color: Colors.orange,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) {
                              final isPeak = _isPeakValue(complaintSpots, spot.y);
                              return FlDotCirclePainter(
                                radius: isPeak ? 5 : 3,
                                color: Colors.orange,
                                strokeWidth: isPeak ? 2 : 1,
                                strokeColor: isPeak ? Colors.deepOrange : Colors.transparent,
                              );
                            },
                          ),
                          belowBarData: BarAreaData(show: true, color: Colors.orange.withOpacity(0.2)),
                        ),
                      if (_showConnections)
                        LineChartBarData(
                          spots: connectionSpots,
                          isCurved: true,
                          color: Colors.purple,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) {
                              final isPeak = _isPeakValue(connectionSpots, spot.y);
                              return FlDotCirclePainter(
                                radius: isPeak ? 5 : 3,
                                color: Colors.purple,
                                strokeWidth: isPeak ? 2 : 1,
                                strokeColor: isPeak ? Colors.deepPurple : Colors.transparent,
                              );
                            },
                          ),
                          belowBarData: BarAreaData(show: true, color: Colors.purple.withOpacity(0.2)),
                        ),
                    ],
                    lineTouchData: LineTouchData(
                      enabled: true,
                      touchTooltipData: LineTouchTooltipData(
                        tooltipRoundedRadius: 8,
                        tooltipPadding: const EdgeInsets.all(8),
                        getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
                          return touchedBarSpots.map((barSpot) {
                            final label = barSpot.barIndex == 0 ? 'stats_kpi_complaints'.tr() : 'stats_kpi_requests'.tr();
                            final month = _getMonthName(barSpot.x.toInt(), 12);
                            return LineTooltipItem(
                              '$label\n$month, العدد, ${barSpot.y.toInt()}',
                              const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            );
                          }).toList();
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('احصائيات', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF003DA5))),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _buildStatCard(title: 'stats_kpi_complaints'.tr(), stats: complaintStats, color: Colors.orange)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildStatCard(title: 'stats_kpi_requests'.tr(), stats: connectionStats, color: Colors.purple)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPeriodButton(String label, String value, String selectedPeriod, Function(String) onPressed) {
    final isSelected = selectedPeriod == value;
    return GestureDetector(
      onTap: () => onPressed(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: isSelected ? const Color(0xFF003DA5) : Colors.grey.shade200, borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.black)),
      ),
    );
  }

  Widget _buildMonthLabel(int index, int period) {
    final now = DateTime.now();
    final monthDate = now.subtract(Duration(days: (period - 1 - index) * 30));
    const months = ['JAN', 'FEV', 'MAR', 'AVR', 'MAI', 'JUN', 'JUL', 'AOU', 'SEP', 'OCT', 'NOV', 'DEC'];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(months[monthDate.month - 1], style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
    );
  }

  String _getMonthName(int index, int period) {
    final now = DateTime.now();
    final monthDate = now.subtract(Duration(days: (period - 1 - index) * 30));
    const monthNames = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return '${monthNames[monthDate.month - 1]} ${monthDate.year}';
  }

  bool _isPeakValue(List<FlSpot> spots, double value) {
    if (spots.isEmpty) return false;
    final max = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    return value == max;
  }

  Map<String, dynamic> _calculateStats(List<FlSpot> spots) {
    if (spots.isEmpty) return {'total': 0, 'average': 0.0, 'min': 0, 'max': 0};
    final values = spots.map((s) => s.y.toInt()).toList();
    final total = values.fold<int>(0, (sum, val) => sum + val);
    final average = total / values.length;
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    return {'total': total, 'average': average.toStringAsFixed(1), 'min': min, 'max': max};
  }

  Widget _buildStatCard({required String title, required Map<String, dynamic> stats, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: color.withOpacity(0.05), borderRadius: BorderRadius.circular(6), border: Border.all(color: color.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('مجموع', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)), Text(stats['total'].toString(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color))]),
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('متوسط', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)), Text(stats['average'].toString(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color))]),
        ],
      ),
    );
  }

  Map<String, List<FlSpot>> _generateMonthlyDataForPeriod(List<Complaint> complaints, List<ConnectionRequest> connections, int monthsCount) {
    final complaintSpots = <FlSpot>[];
    final connectionSpots = <FlSpot>[];
    for (int i = 0; i < monthsCount; i++) {
      final now = DateTime.now();
      final monthDate = now.subtract(Duration(days: (monthsCount - 1 - i) * 30));
      final monthComplaints = complaints.where((c) => c.createdAt != null && c.createdAt!.year == monthDate.year && c.createdAt!.month == monthDate.month).length;
      final monthConnections = connections.where((c) => c.createdAt != null && c.createdAt!.year == monthDate.year && c.createdAt!.month == monthDate.month).length;
      complaintSpots.add(FlSpot(i.toDouble(), monthComplaints.toDouble()));
      connectionSpots.add(FlSpot(i.toDouble(), monthConnections.toDouble()));
    }
    return {'complaints': complaintSpots, 'connections': connectionSpots};
  }

  Widget _buildBarChart(AdminStats stats) {
    final typeData = _groupConnectionsByType(stats.connections);
    if (typeData.isEmpty) {
      return Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
        padding: const EdgeInsets.all(16),
        height: 250,
        child: Center(child: Text('Aucune donnée disponible', style: TextStyle(color: Colors.grey.shade600))),
      );
    }
    final typesList = typeData.keys.toList();
    final barGroups = typeData.entries.toList().asMap().entries.map((e) => BarChartGroupData(x: e.key, barRods: [BarChartRodData(toY: e.value.value.toDouble(), color: Colors.blue.withOpacity(0.7), width: 16)])).toList();
    final maxValue = typeData.values.reduce((a, b) => a > b ? a : b).toDouble();
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        height: 250,
        child: BarChart(
          BarChartData(
            gridData: FlGridData(show: true, drawVerticalLine: false),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < typesList.length) return SideTitleWidget(axisSide: meta.axisSide, child: Text(typesList[index], style: const TextStyle(fontSize: 10)));
                return const SizedBox.shrink();
              })),
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: const TextStyle(fontSize: 10)))),
            ),
            borderData: FlBorderData(show: false),
            barGroups: barGroups,
            maxY: maxValue + 5,
          ),
        ),
      ),
    );
  }

  Map<String, int> _groupConnectionsByType(List<ConnectionRequest> connections) {
    final map = <String, int>{};
    for (var c in connections) {
      map[c.serviceType] = (map[c.serviceType] ?? 0) + 1;
    }
    return map;
  }

  Widget _buildActivityFeed(AdminStats stats) {
    final activities = _generateActivities(stats);
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        children: activities.take(10).map((activity) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: activity['color'].withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(activity['icon'] as IconData, color: activity['color'] as Color, size: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(activity['title'] as String, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(activity['subtitle'] as String, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                Text(activity['time'] as String, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  List<Map<String, dynamic>> _generateActivities(AdminStats stats) {
    return [
      {'title': 'stats_activity_complaint_created'.tr(), 'subtitle': "${'stats_activity_complaint_category'.tr()}: Facturation", 'time': 'il y a 5 min', 'icon': Icons.assignment_late, 'color': Colors.red},
      {'title': 'stats_activity_complaint_resolved'.tr(), 'subtitle': "${'stats_activity_by'.tr()}: Ahmed M.", 'time': 'il y a 32 min', 'icon': Icons.check_circle, 'color': Colors.green},
      {'title': 'stats_activity_new_connection'.tr(), 'subtitle': "${'stats_activity_type'.tr()}: Électricité", 'time': 'il y a 1h 15', 'icon': Icons.electrical_services, 'color': Colors.blue},
      {'title': 'stats_activity_user_registered'.tr(), 'subtitle': "${'stats_activity_commune'.tr()}: Alger", 'time': 'il y a 2h', 'icon': Icons.person_add, 'color': Colors.cyan},
      {'title': 'stats_activity_announcement'.tr(), 'subtitle': 'Maintenance programmée', 'time': 'il y a 3h 45', 'icon': Icons.campaign, 'color': Colors.purple},
      {'title': 'stats_activity_user_blocked'.tr(), 'subtitle': "${'stats_activity_reason'.tr()}: Spam", 'time': 'il y a 5h', 'icon': Icons.block, 'color': Colors.orange},
    ];
  }

  Widget _buildComplaintsTable(AdminStats stats) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(Colors.grey.shade100),
          columns: [DataColumn(label: Text('stats_table_id'.tr())), DataColumn(label: Text('stats_table_date'.tr())), DataColumn(label: Text('stats_table_category'.tr())), DataColumn(label: Text('stats_table_status'.tr())), DataColumn(label: Text('stats_table_priority'.tr()))],
          rows: stats.complaints.take(10).map((complaint) {
            return DataRow(cells: [
              DataCell(Text(complaint.id.length > 8 ? complaint.id.substring(0, 8) : complaint.id, style: const TextStyle(fontSize: 11))),
              DataCell(Text(complaint.createdAt != null ? DateFormat('dd/MM/yyyy').format(complaint.createdAt!) : '-', style: const TextStyle(fontSize: 11))),
              DataCell(Text(complaint.category, style: const TextStyle(fontSize: 11))),
              DataCell(Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: _getStatusColor(complaint.status).withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                child: Text(complaint.status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _getStatusColor(complaint.status))),
              )),
              DataCell(Text(complaint.priority ?? 'stats_priority_normal'.tr(), style: TextStyle(fontSize: 11, color: _getPriorityColor(complaint.priority ?? 'stats_priority_normal'.tr()), fontWeight: FontWeight.w600))),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Attente':
        return Colors.amber;
      case 'En Cours':
        return Colors.blue;
      case 'Résolue':
        return Colors.green;
      case 'Rejetée':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'Urgent':
        return Colors.red;
      case 'Élevée':
        return Colors.orange;
      case 'Normal':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Widget _buildSectionCard({required String title, required String subtitle, required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))]),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color, size: 28)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF2D3142)), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade600), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: color, size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class UserStatsDetailScreen extends StatefulWidget {
  final AdminStats stats;
  const UserStatsDetailScreen({Key? key, required this.stats}) : super(key: key);
  @override
  State<UserStatsDetailScreen> createState() => _UserStatsDetailScreenState();
}

class _UserStatsDetailScreenState extends State<UserStatsDetailScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);
  int _viewMode = 0;

  @override
  Widget build(BuildContext context) {
    final clientCount = widget.stats.users.where((u) => u.role == 'client').length;
    final adminCount = widget.stats.users.where((u) => u.role == 'admin').length;
    final blockedCount = widget.stats.users.where((u) => u.isBlocked).length;
    final deletedCount = widget.stats.users.where((u) => u.isDeleted).length;
    final verifiedCount = widget.stats.users.where((u) => u.isVerified).length;
    final totalUsers = widget.stats.users.length;
    final data = {'Clients': clientCount, 'Admins': adminCount, 'Vérifiés': verifiedCount, 'Bloqués': blockedCount, 'Supprimés': deletedCount};

    return Scaffold(
      appBar: AppBar(backgroundColor: _blueSonelgaz, foregroundColor: Colors.white, title: Text('stats_users_detail_title'.tr()), elevation: 0),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [_lightBlueBg, Colors.white])),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildModernButton('stats_view_bars'.tr(), Icons.bar_chart, 0),
                    const SizedBox(width: 12),
                    _buildModernButton('stats_view_donut'.tr(), Icons.pie_chart, 1),
                    const SizedBox(width: 12),
                    _buildModernButton('stats_view_table'.tr(), Icons.table_chart, 2),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (_viewMode == 0) _buildBarChartView(data, totalUsers) else if (_viewMode == 1) _buildDonutChartView(data) else _buildTableView(data),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernButton(String label, IconData icon, int index) {
    final isSelected = _viewMode == index;
    return GestureDetector(
      onTap: () => setState(() => _viewMode = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF003DA5) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xFF003DA5) : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.grey.shade600, size: 20),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.black)),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChartView(Map<String, int> data, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: data.entries.map((e) {
        final percentage = (e.value / total * 100);
        final color = _getColorForLabel(e.key);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(_getLabel(e.key), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)), Text('${e.value} (${percentage.toStringAsFixed(1)}%)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color))]),
              const SizedBox(height: 8),
              ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: percentage / 100, minHeight: 8, backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation(color))),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDonutChartView(Map<String, int> data) {
    return Column(
      children: [
        Container(
          height: 250,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
          child: PieChart(PieChartData(
            sections: data.entries.toList().asMap().entries.map((e) {
              final total = data.values.fold<int>(0, (a, b) => a + b);
              return PieChartSectionData(value: e.value.value.toDouble(), title: '${(e.value.value / total * 100).toStringAsFixed(0)}%', color: _getColorForLabel(e.value.key), radius: 60);
            }).toList(),
            centerSpaceRadius: 40,
          )),
        ),
        const SizedBox(height: 16),
        ..._buildLegend(data),
      ],
    );
  }

  Widget _buildTableView(Map<String, int> data) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        children: data.entries.map((e) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(_getLabel(e.key), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))), Text('${e.value}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF003DA5)))]),
          );
        }).toList(),
      ),
    );
  }

  List<Widget> _buildLegend(Map<String, int> data) {
    return data.entries.map((e) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: _getColorForLabel(e.key), borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Expanded(child: Text(_getLabel(e.key), style: const TextStyle(fontSize: 12))),
            Text('${e.value}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }).toList();
  }

  String _getLabel(String key) {
    switch (key) {
      case 'Clients':
        return 'stats_users_clients'.tr();
      case 'Admins':
        return 'stats_users_admins'.tr();
      case 'Vérifiés':
        return 'stats_users_verified'.tr();
      case 'Bloqués':
        return 'stats_users_blocked'.tr();
      case 'Supprimés':
        return 'stats_users_deleted'.tr();
      default:
        return key;
    }
  }

  Color _getColorForLabel(String label) {
    switch (label) {
      case 'Clients':
        return Colors.blue;
      case 'Admins':
        return Colors.purple;
      case 'Vérifiés':
        return Colors.green;
      case 'Bloqués':
        return Colors.red;
      case 'Supprimés':
        return Colors.grey;
      default:
        return Colors.indigo;
    }
  }
}


class ComplaintStatsDetailScreen extends StatefulWidget {
  final AdminStats stats;
  const ComplaintStatsDetailScreen({Key? key, required this.stats}) : super(key: key);
  @override
  State<ComplaintStatsDetailScreen> createState() => _ComplaintStatsDetailScreenState();
}

class _ComplaintStatsDetailScreenState extends State<ComplaintStatsDetailScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);
  int _viewMode = 0;

  @override
  Widget build(BuildContext context) {
    final complaintsByStatus = _groupComplaintsByStatus(widget.stats.complaints);
    final complaintsByCategory = _groupComplaintsByCategory(widget.stats.complaints);

    return Scaffold(
      appBar: AppBar(backgroundColor: _blueSonelgaz, foregroundColor: Colors.white, title: Text('stats_complaints_detail_title'.tr()), elevation: 0),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [_lightBlueBg, Colors.white])),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildModernButton('stats_view_bars'.tr(), Icons.bar_chart, 0),
                    const SizedBox(width: 12),
                    _buildModernButton('stats_view_donut'.tr(), Icons.pie_chart, 1),
                    const SizedBox(width: 12),
                    _buildModernButton('stats_view_table'.tr(), Icons.table_chart, 2),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('stats_by_status'.tr(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _blueSonelgaz)),
              const SizedBox(height: 12),
              if (_viewMode == 0) _buildBarChartView(complaintsByStatus, widget.stats.complaints.length) else if (_viewMode == 1) _buildDonutChartView(complaintsByStatus) else _buildTableView(complaintsByStatus),
              const SizedBox(height: 24),
              Text('stats_by_category'.tr(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _blueSonelgaz)),
              const SizedBox(height: 12),
              if (_viewMode == 0) _buildBarChartView(complaintsByCategory, widget.stats.complaints.length) else if (_viewMode == 1) _buildDonutChartView(complaintsByCategory) else _buildTableView(complaintsByCategory),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernButton(String label, IconData icon, int index) {
    final isSelected = _viewMode == index;
    return GestureDetector(
      onTap: () => setState(() => _viewMode = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF003DA5) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xFF003DA5) : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.grey.shade600, size: 20),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.black)),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChartView(Map<String, int> data, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: data.entries.map((e) {
        final percentage = total > 0 ? (e.value / total * 100) : 0.0;
        final color = _getColorForStatus(e.key);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(e.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))), Text('${e.value} (${percentage.toStringAsFixed(1)}%)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color))]),
              const SizedBox(height: 8),
              ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: percentage / 100, minHeight: 8, backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation(color))),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDonutChartView(Map<String, int> data) {
    return Column(
      children: [
        Container(
          height: 250,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
          child: PieChart(PieChartData(
            sections: data.entries.toList().asMap().entries.map((e) {
              final total = data.values.fold<int>(0, (a, b) => a + b);
              return PieChartSectionData(value: e.value.value.toDouble(), title: '${(e.value.value / total * 100).toStringAsFixed(0)}%', color: _getColorForStatus(e.value.key), radius: 60);
            }).toList(),
            centerSpaceRadius: 40,
          )),
        ),
        const SizedBox(height: 16),
        ..._buildLegend(data),
      ],
    );
  }

  Widget _buildTableView(Map<String, int> data) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: [DataColumn(label: Text('stats_table_category'.tr())), DataColumn(label: Text('stats_table_count'.tr()))],
          rows: data.entries.map((e) => DataRow(cells: [DataCell(Text(e.key)), DataCell(Text('${e.value}'))])).toList(),
        ),
      ),
    );
  }

  List<Widget> _buildLegend(Map<String, int> data) {
    return data.entries.map((e) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: _getColorForStatus(e.key), borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Expanded(child: Text(e.key, style: const TextStyle(fontSize: 12))),
            Text('${e.value}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }).toList();
  }

  Map<String, int> _groupComplaintsByStatus(List<Complaint> complaints) {
    final map = <String, int>{};
    for (var c in complaints) {
      map[c.status] = (map[c.status] ?? 0) + 1;
    }
    return map;
  }

  Map<String, int> _groupComplaintsByCategory(List<Complaint> complaints) {
    final map = <String, int>{};
    for (var c in complaints) {
      map[c.category] = (map[c.category] ?? 0) + 1;
    }
    return map;
  }

  Color _getColorForStatus(String status) {
    if (status.contains('Attente')) return Colors.amber;
    if (status.contains('En Cours')) return Colors.blue;
    if (status.contains('Résolue')) return Colors.green;
    if (status.contains('Rejetée')) return Colors.red;
    return Colors.indigo;
  }
}


class ConnectionStatsDetailScreen extends StatefulWidget {
  final AdminStats stats;
  const ConnectionStatsDetailScreen({Key? key, required this.stats}) : super(key: key);
  @override
  State<ConnectionStatsDetailScreen> createState() => _ConnectionStatsDetailScreenState();
}

class _ConnectionStatsDetailScreenState extends State<ConnectionStatsDetailScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);
  int _viewMode = 0;

  @override
  Widget build(BuildContext context) {
    final connectionsByStatus = _groupConnectionsByStatus(widget.stats.connections);
    final connectionsByService = _groupConnectionsByService(widget.stats.connections);

    return Scaffold(
      appBar: AppBar(backgroundColor: _blueSonelgaz, foregroundColor: Colors.white, title: Text('stats_kpi_connection_requests'.tr()), elevation: 0),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [_lightBlueBg, Colors.white])),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildModernButton('stats_view_bars'.tr(), Icons.bar_chart, 0),
                    const SizedBox(width: 12),
                    _buildModernButton('stats_view_donut'.tr(), Icons.pie_chart, 1),
                    const SizedBox(width: 12),
                    _buildModernButton('stats_view_table'.tr(), Icons.table_chart, 2),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text('stats_by_status'.tr(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _blueSonelgaz)),
              const SizedBox(height: 12),
              if (_viewMode == 0) _buildBarChartView(connectionsByStatus, widget.stats.connections.length) else if (_viewMode == 1) _buildDonutChartView(connectionsByStatus) else _buildTableView(connectionsByStatus),
              const SizedBox(height: 24),
              Text('stats_by_service_type'.tr(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _blueSonelgaz)),
              const SizedBox(height: 12),
              if (_viewMode == 0) _buildBarChartView(connectionsByService, widget.stats.connections.length) else if (_viewMode == 1) _buildDonutChartView(connectionsByService) else _buildTableView(connectionsByService),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernButton(String label, IconData icon, int index) {
    final isSelected = _viewMode == index;
    return GestureDetector(
      onTap: () => setState(() => _viewMode = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF003DA5) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xFF003DA5) : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.grey.shade600, size: 20),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.black)),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChartView(Map<String, int> data, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: data.entries.map((e) {
        final percentage = total > 0 ? (e.value / total * 100) : 0.0;
        final color = _generateDistinctColor(e.key);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(e.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))), Text('${e.value} (${percentage.toStringAsFixed(1)}%)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color))]),
              const SizedBox(height: 8),
              ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: percentage / 100, minHeight: 8, backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation(color))),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDonutChartView(Map<String, int> data) {
    return Column(
      children: [
        Container(
          height: 250,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
          child: PieChart(PieChartData(
            sections: data.entries.toList().asMap().entries.map((e) {
              final total = data.values.fold<int>(0, (a, b) => a + b);
              return PieChartSectionData(value: e.value.value.toDouble(), title: '${(e.value.value / total * 100).toStringAsFixed(0)}%', color: _generateDistinctColor(e.value.key), radius: 60);
            }).toList(),
            centerSpaceRadius: 40,
          )),
        ),
        const SizedBox(height: 16),
        ..._buildLegend(data),
      ],
    );
  }

  Widget _buildTableView(Map<String, int> data) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: [DataColumn(label: Text('stats_table_type'.tr())), DataColumn(label: Text('stats_table_count'.tr()))],
          rows: data.entries.map((e) => DataRow(cells: [DataCell(Text(e.key)), DataCell(Text('${e.value}'))])).toList(),
        ),
      ),
    );
  }

  List<Widget> _buildLegend(Map<String, int> data) {
    return data.entries.map((e) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: _generateDistinctColor(e.key), borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Expanded(child: Text(e.key, style: const TextStyle(fontSize: 12))),
            Text('${e.value}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }).toList();
  }

  Color _generateDistinctColor(String key) {
    final palette = [
      Colors.red.shade600,
      Colors.blue.shade600,
      Colors.green.shade600,
      Colors.orange.shade600,
      Colors.purple.shade600,
      Colors.teal.shade600,
      Colors.pink.shade600,
      Colors.cyan.shade600,
      Colors.amber.shade700,
      Colors.indigo.shade600,
      Colors.lime.shade600,
      Colors.deepOrange.shade600,
    ];

    int hash = key.hashCode.abs();
    int colorIndex = hash % palette.length;

    return palette[colorIndex];
  }

  Map<String, int> _groupConnectionsByStatus(List<ConnectionRequest> connections) {
    final map = <String, int>{};
    for (var c in connections) {
      map[c.status] = (map[c.status] ?? 0) + 1;
    }
    return map;
  }

  Map<String, int> _groupConnectionsByService(List<ConnectionRequest> connections) {
    final map = <String, int>{};
    for (var c in connections) {
      map[c.serviceType] = (map[c.serviceType] ?? 0) + 1;
    }
    return map;
  }
}


class AnnouncementStatsDetailScreen extends StatefulWidget {
  final AdminStats stats;
  const AnnouncementStatsDetailScreen({Key? key, required this.stats}) : super(key: key);
  @override
  State<AnnouncementStatsDetailScreen> createState() => _AnnouncementStatsDetailScreenState();
}

class _AnnouncementStatsDetailScreenState extends State<AnnouncementStatsDetailScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);
  int _viewMode = 0;

  @override
  Widget build(BuildContext context) {
    final announcementsByStatus = _groupAnnouncementsByStatus(widget.stats.announcements);

    return Scaffold(
      appBar: AppBar(backgroundColor: _blueSonelgaz, foregroundColor: Colors.white, title: Text('stats_kpi_announcements'.tr()), elevation: 0),
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [_lightBlueBg, Colors.white])),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildModernButton('stats_view_bars'.tr(), Icons.bar_chart, 0),
                    const SizedBox(width: 12),
                    _buildModernButton('stats_view_donut'.tr(), Icons.pie_chart, 1),
                    const SizedBox(width: 12),
                    _buildModernButton('stats_view_table'.tr(), Icons.table_chart, 2),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (_viewMode == 0) _buildBarChartView(announcementsByStatus, widget.stats.announcements.length) else if (_viewMode == 1) _buildDonutChartView(announcementsByStatus) else _buildTableView(announcementsByStatus),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernButton(String label, IconData icon, int index) {
    final isSelected = _viewMode == index;
    return GestureDetector(
      onTap: () => setState(() => _viewMode = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF003DA5) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? const Color(0xFF003DA5) : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.grey.shade600, size: 20),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.black)),
          ],
        ),
      ),
    );
  }

  Color _generateDistinctColor(String key) {
    final palette = [
      Colors.red.shade600,
      Colors.blue.shade600,
      Colors.green.shade600,
      Colors.orange.shade600,
      Colors.purple.shade600,
      Colors.teal.shade600,
      Colors.pink.shade600,
      Colors.cyan.shade600,
      Colors.amber.shade700,
      Colors.indigo.shade600,
      Colors.lime.shade600,
      Colors.deepOrange.shade600,
    ];

    int hash = key.hashCode.abs();
    int colorIndex = hash % palette.length;

    return palette[colorIndex];
  }

  Widget _buildBarChartView(Map<String, int> data, int total) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: data.entries.map((e) {
        final percentage = total > 0 ? (e.value / total * 100) : 0.0;
        final color = _generateDistinctColor(e.key);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(e.key, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))), Text('${e.value} (${percentage.toStringAsFixed(1)}%)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color))]),
              const SizedBox(height: 8),
              ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: percentage / 100, minHeight: 8, backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation(color))),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDonutChartView(Map<String, int> data) {
    return Column(
      children: [
        Container(
          height: 250,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
          child: PieChart(PieChartData(
            sections: data.entries.toList().asMap().entries.map((e) {
              final total = data.values.fold<int>(0, (a, b) => a + b);
              return PieChartSectionData(value: e.value.value.toDouble(), title: '${(e.value.value / total * 100).toStringAsFixed(0)}%', color: _generateDistinctColor(e.value.key), radius: 60);
            }).toList(),
            centerSpaceRadius: 40,
          )),
        ),
        const SizedBox(height: 16),
        ..._buildLegend(data),
      ],
    );
  }

  Widget _buildTableView(Map<String, int> data) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: [DataColumn(label: Text('stats_table_status'.tr())), DataColumn(label: Text('stats_table_count'.tr()))],
          rows: data.entries.map((e) => DataRow(cells: [DataCell(Text(e.key)), DataCell(Text('${e.value}'))])).toList(),
        ),
      ),
    );
  }

  List<Widget> _buildLegend(Map<String, int> data) {
    return data.entries.map((e) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: _generateDistinctColor(e.key), borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Expanded(child: Text(e.key, style: const TextStyle(fontSize: 12))),
            Text('${e.value}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }).toList();
  }

  Map<String, int> _groupAnnouncementsByStatus(List<Announcement> announcements) {
    final map = <String, int>{};
    for (var a in announcements) {
      map[a.status] = (map[a.status] ?? 0) + 1;
    }
    return map;
  }
}


class AdminStats {
  final List<AppUser> users;
  final List<Complaint> complaints;
  final List<Announcement> announcements;
  final List<ConnectionRequest> connections;
  AdminStats({required this.users, required this.complaints, required this.announcements, required this.connections});
}

class _KPIItem {
  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final String variation;
  _KPIItem(this.title, this.count, this.icon, this.color, this.variation);
}