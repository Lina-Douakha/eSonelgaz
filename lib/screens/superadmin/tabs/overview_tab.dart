import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:easy_localization/easy_localization.dart';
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
  static const Color purpleAccent = Color(0xFF8B5CF6);
}

class OverviewTab extends StatefulWidget {
  final AuditStats? stats;
  final List<AnomalyDetected> anomalies;
  final List<AnomalyDetected> recentAnomalies;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onViewAnomalies;

  const OverviewTab({
    Key? key,
    required this.stats,
    required this.anomalies,
    required this.recentAnomalies,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onViewAnomalies,
  }) : super(key: key);

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab>
    with TickerProviderStateMixin {
  late AnimationController _refreshController;
  late AnimationController _entranceController;
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _refreshController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _entranceController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scrollController = ScrollController();
    _entranceController.forward();
  }

  @override
  void didUpdateWidget(OverviewTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRefreshing && !_refreshController.isAnimating) {
      _refreshController.repeat();
    } else if (!widget.isRefreshing && _refreshController.isAnimating) {
      _refreshController.stop();
    }
  }

  @override
  void dispose() {
    _refreshController.dispose();
    _entranceController.dispose();
    _scrollController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    if (widget.stats == null) {
      return _buildSkeletonLoading();
    }

    final isMobile = MediaQuery.of(context).size.width < 600;

    return FadeTransition(
      opacity: _entranceController,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _entranceController, curve: Curves.easeOut)),
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              SizedBox(height: 24),
              _buildHealthScoreCard(),
              SizedBox(height: 24),
              _buildStatisticsSection(isMobile),
              SizedBox(height: 24),
              _buildPerformanceSection(),
              SizedBox(height: 24),
              _buildSecuritySection(),
              SizedBox(height: 24),
              _buildActivitySection(),
              SizedBox(height: 24),
             
            ],
          ),
        ),
      ),
    );
  }

  
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'overview'.tr(),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: SonelgazColors.darkText,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'lastUpdated'.tr() + ': ${_formatTime(DateTime.now())}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: SonelgazColors.lightText,
              ),
            ),
          ],
        ),
        ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.0).animate(
            CurvedAnimation(parent: _entranceController, curve: Curves.elasticOut),
          ),
          child: RotationTransition(
            turns: _refreshController,
            child: Material(
              shape: CircleBorder(),
              color: SonelgazColors.blueSonelgaz.withOpacity(0.1),
              child: IconButton(
                icon: Icon(Icons.refresh, color: SonelgazColors.blueSonelgaz),
                onPressed: widget.isRefreshing ? null : widget.onRefresh,
                splashRadius: 24,
                tooltip: 'refresh'.tr(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  
  Widget _buildHealthScoreCard() {
    final anomalyPercentage = widget.stats!.totalLogs > 0
        ? (widget.stats!.suspiciousCount / widget.stats!.totalLogs * 100)
        : 0.0;
    final healthScore = 100 - anomalyPercentage;

    return ScaleTransition(
      scale: Tween<double>(begin: 0.9, end: 1.0).animate(
        CurvedAnimation(parent: _entranceController, curve: Curves.easeOut),
      ),
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              SonelgazColors.blueSonelgaz,
              SonelgazColors.blueSonelgaz.withOpacity(0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: SonelgazColors.blueSonelgaz.withOpacity(0.3),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'systemHealth'.tr(),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '${healthScore.toStringAsFixed(1)}%',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        healthScore >= 80
                            ? Icons.trending_up
                            : healthScore >= 50
                                ? Icons.trending_flat
                                : Icons.trending_down,
                        color: healthScore >= 80
                            ? SonelgazColors.successGreen
                            : healthScore >= 50
                                ? SonelgazColors.warningOrange
                                : SonelgazColors.errorRed,
                        size: 18,
                      ),
                      SizedBox(width: 4),
                      Text(
                        healthScore >= 80
                            ? 'excellent'.tr()
                            : healthScore >= 50
                                ? 'acceptable'.tr()
                                : 'atRisk'.tr(),
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white10,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: healthScore / 100,
                      strokeWidth: 8,
                      backgroundColor: Colors.white10,
                      valueColor: AlwaysStoppedAnimation(
                        healthScore >= 80
                            ? SonelgazColors.successGreen
                            : healthScore >= 50
                                ? SonelgazColors.warningOrange
                                : SonelgazColors.errorRed,
                      ),
                    ),
                  ),
                  Text(
                    '${healthScore.toInt()}',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  
  Widget _buildStatisticsSection(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('statistics'.tr()),
        SizedBox(height: 12),
        GridView.count(
          crossAxisCount: isMobile ? 2 : 3,
          shrinkWrap: true,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          physics: NeverScrollableScrollPhysics(),
          children: [
            _buildEnhancedStatCard(
              'totalLogs'.tr(),
              widget.stats!.totalLogs.toString(),
              SonelgazColors.blueSonelgaz,
              Icons.description,
              
            ),
            _buildEnhancedStatCard(
              'last24h'.tr(),
              widget.stats!.logsLast24h.toString(),
              SonelgazColors.orangeSonelgaz,
              Icons.history,
              
            ),
            _buildEnhancedStatCard(
              'activeUsers'.tr(),
              widget.stats!.activeUsers.toString(),
              SonelgazColors.purpleAccent,
              Icons.people,
             
            ),
          ],
        ),
      ],
    );
  }

  
  Widget _buildPerformanceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('performance'.tr()),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildEnhancedStatCard(
                'success'.tr(),
                widget.stats!.successCount.toString(),
                SonelgazColors.successGreen,
                Icons.check_circle,
               
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildEnhancedStatCard(
                'failures'.tr(),
                widget.stats!.failureCount.toString(),
                SonelgazColors.errorRed,
                Icons.error,
               
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        _buildChartDistribution(
          widget.stats!.actionTypeDistribution,
          'actionsDistribution'.tr(),
        ),
      ],
    );
  }

  
  Widget _buildSecuritySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
       
        SizedBox(height: 12),
        _buildChartDistribution(
          widget.stats!.entityTypeDistribution,
          'entitiesDistribution'.tr(),
        ),
      ],
    );
  }

  
  Widget _buildActivitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('activity'.tr()),
        SizedBox(height: 12),
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SonelgazColors.lightBlueBg,
            border: Border.all(color: SonelgazColors.borderLight),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildActivityStat(
                'today'.tr(),
                widget.stats!.logsLast24h.toString(),
              ),
              Container(width: 1, height: 40, color: SonelgazColors.borderLight),
              _buildActivityStat(
                'total'.tr(),
                widget.stats!.totalLogs.toString(),
              ),
            ],
          ),
        ),
      ],
    );
  }


  
  Widget _buildEnhancedStatCard(
    String label,
    String value,
    Color color,
    IconData icon,
  
  ) {
    return Material(
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$label: $value')),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withOpacity(0.08), color.withOpacity(0.02)],
            ),
            border: Border.all(color: color.withOpacity(0.3), width: 1.5),
          ),
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: color, size: 24),
                
                ],
              ),
              SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: SonelgazColors.lightText,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              _buildMiniSparkline(color),
            ],
          ),
        ),
      ),
    );
  }

  
  Widget _buildMiniSparkline(Color color) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: LinearProgressIndicator(
        value: 0.7,
        minHeight: 4,
        backgroundColor: color.withOpacity(0.1),
        valueColor: AlwaysStoppedAnimation(color.withOpacity(0.5)),
      ),
    );
  }

  
  Widget _buildChartDistribution(Map<String, int> distribution, String title) {
    if (distribution.isEmpty) return Text('noData'.tr());

    final sorted = distribution.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top3 = sorted.take(3).toList();
    final hasMore = sorted.length > 3;

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SonelgazColors.borderLight),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: SonelgazColors.darkText,
            ),
          ),
          SizedBox(height: 16),
          ...top3.asMap().entries.map((e) {
            final index = e.key;
            final entry = e.value;
            final total = sorted.fold<int>(0, (sum, item) => sum + item.value);
            final percentage = (entry.value / total * 100).toStringAsFixed(1);
            final colors = [
              SonelgazColors.blueSonelgaz,
              SonelgazColors.orangeSonelgaz,
              SonelgazColors.warningOrange,
            ];

            return Padding(
              padding: EdgeInsets.only(bottom: index < top3.length - 1 ? 12 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors[index % colors.length],
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                entry.key,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${entry.value} ($percentage%)',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: SonelgazColors.lightText,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: entry.value / sorted.first.value,
                      minHeight: 8,
                      backgroundColor: SonelgazColors.lightBlueBg,
                      valueColor: AlwaysStoppedAnimation(
                        colors[index % colors.length],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          
        ],
      ),
    );
  }

  

  
  Widget _buildActivityStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: SonelgazColors.blueSonelgaz,
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: SonelgazColors.lightText,
          ),
        ),
      ],
    );
  }

  
  Widget _buildSkeletonLoading() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSkeletonBar(80, 24),
          SizedBox(height: 24),
          _buildSkeletonCard(double.infinity, 120),
          SizedBox(height: 24),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: List.generate(
              3,
              (_) => _buildSkeletonCard(double.infinity, 150),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonBar(double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: SonelgazColors.borderLight,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildSkeletonCard(double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: SonelgazColors.lightBlueBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SonelgazColors.borderLight),
      ),
    );
  }

  Widget _buildNoAnomaliesCard() {
    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Color(0xFFF0FDF4),
        border: Border.all(color: Color(0xFFBBF7D0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(Icons.check_circle, color: SonelgazColors.successGreen, size: 48),
          SizedBox(height: 12),
          Text(
            'systemSecure'.tr(),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Color(0xFF047857),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'noAnomaliesDetected'.tr(),
            style: TextStyle(
              color: Color(0xFF059669),
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
        color: SonelgazColors.darkText,
        letterSpacing: 0.3,
      ),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
      case 'high':
        return SonelgazColors.errorRed;
      case 'medium':
      case 'warning':
        return SonelgazColors.warningOrange;
      case 'low':
        return Color(0xFFFCD34D);
      default:
        return SonelgazColors.lightText;
    }
  }

  IconData _getSeverityIcon(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
      case 'high':
        return Icons.error_rounded;
      case 'medium':
      case 'warning':
        return Icons.warning_rounded;
      case 'low':
        return Icons.info_rounded;
      default:
        return Icons.help_rounded;
    }
  }

  String _formatTime(DateTime time) {
    return DateFormat('HH,mm').format(time);
  }
}