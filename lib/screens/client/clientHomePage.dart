import 'dart:async';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'create_complaint_screen.dart';
import 'complaints_list_screen.dart';
import 'create_connection_request_screen.dart';
import 'complaint_details_screen.dart';
import 'client_profile_screen.dart';
import 'notifications_screen.dart';
import 'Myconnection_requests.dart';
import 'announcements_screen.dart';
import '../../services/complaint_service.dart' as complaintService;
import '../../models/complaint.dart';
import '../../services/notification_service.dart';
import '../../services/announcement_service.dart';
import '../../services/announcement_watcher.dart';
import '../../models/announcement.dart';
import '../../services/connection_request_service.dart';
import '../../models/connection_request.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  int _currentIndex = 0;
  final ConnectionRequestService _connectionRequestService = ConnectionRequestService();
  late final complaintService.ComplaintService _complaintService;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _userName = '';

  Future<Map<String, int>>? _statsFuture;

  
  late final AnnouncementService _announcementService;
  late final AnnouncementWatcher _announcementWatcher;
  String? _floatingTitle;
  String? _floatingBody;
  String? _floatingAnnouncementId;
  Timer? _hideFloatingTimer;

  
 @override
void initState() {
  super.initState();
  _complaintService = complaintService.ComplaintService();
  _loadUserName();
  _statsFuture = _complaintService.getUserStats();

  NotificationService().onNotificationTap = _gererTapNotification;

  _announcementService = AnnouncementService();
  _announcementWatcher = AnnouncementWatcher();

  final userId = _auth.currentUser?.uid;
  if (userId != null) {
    _announcementWatcher.start(userId);
  }
  _announcementWatcher.onNewAnnouncement = _gererNouvelleAnnonce;
  _announcementWatcher.onNotificationTap = _gererTapNotification;
}

  @override
  void dispose() {
    NotificationService().onNotificationTap = null;
    _announcementWatcher.onNewAnnouncement = null;
    _hideFloatingTimer?.cancel();
    super.dispose();
  }

  void _rafraichirStats() {
    if (!mounted) return;
    setState(() {
      _statsFuture = _complaintService.getUserStats();
    });
  }

  Future<void> _gererTapNotification(Map<String, dynamic> data) async {
    final type = data['type'];

    if (type == 'status_change') {
      final reclamationId = data['reclamationId'];
      if (reclamationId == null) return;

      final complaint =
          await _complaintService.getComplaintDetails(reclamationId);

      if (!mounted) return;

      if (complaint != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ComplaintDetailsScreen(complaint: complaint),
          ),
        ).then((_) => _rafraichirStats());
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const NotificationsScreen()),
        );
      }
    } else if (type == 'new_announcement') {
      if (!mounted) return;
      setState(() => _currentIndex = 3);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const NotificationsScreen()),
      );
    }
  }

  
  
  
  
  void _gererNouvelleAnnonce(Announcement announcement) {
    if (!mounted) return;

    _showFloatingAnnouncement(
      announcement.title,
      announcement.content,
      announcement.id,
    );
  }

  void _showFloatingAnnouncement(String titre, String corps, String? announcementId) {
    if (!mounted) return;

    _hideFloatingTimer?.cancel();

    setState(() {
      _floatingTitle = titre;
      _floatingBody = corps;
      _floatingAnnouncementId = announcementId;
    });

    _hideFloatingTimer = Timer(const Duration(seconds: 6), _hideFloatingAnnouncement);
  }

  void _hideFloatingAnnouncement() {
    if (!mounted) return;
    setState(() {
      _floatingTitle = null;
      _floatingBody = null;
      _floatingAnnouncementId = null;
    });
  }

  void _ouvrirAnnonceFlottante() {
    _hideFloatingTimer?.cancel();
    setState(() {
      _floatingTitle = null;
      _floatingBody = null;
      _floatingAnnouncementId = null;
      _currentIndex = 3;
    });
  }

  void _gererTapRaccordement() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateConnectionRequestScreen(),
      ),
    );
  }

  Future<void> _loadUserName() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('Utilisateur non authentifié');
        return;
      }

      final doc = await _firestore.collection('users').doc(userId).get();

      if (!mounted) return;

      if (doc.exists) {
        setState(() {
          _userName = doc.data()?['name'] ?? '';
        });
      } else {
        print('Document utilisateur non trouvé');
      }
    } catch (e) {
      print('Erreur chargement profil: $e');
    }
  }

  Widget _buildFloatingAnnouncementBanner() {
    final titre = _floatingTitle;
    if (titre == null) return const SizedBox.shrink();

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 300),
          offset: Offset.zero,
          curve: Curves.easeOutCubic,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: _ouvrirAnnonceFlottante,
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _blueSonelgaz,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.campaign, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _floatingBody ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('app_name'.tr()),
        automaticallyImplyLeading: false,
      ),
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: [
              _buildPage0(),
              _buildPage1(),
              _buildPage2(),
              _buildPage3(),
              _buildPage4(),
            ],
          ),
          _buildFloatingAnnouncementBanner(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() => _currentIndex = index);
          if (index == 0) _rafraichirStats();
        },
        backgroundColor: Colors.white,
        selectedItemColor: _blueSonelgaz,
        unselectedItemColor: Colors.grey,
        elevation: 8,
        type: BottomNavigationBarType.fixed,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            activeIcon: const Icon(Icons.home),
            label: 'nav_home'.tr(),
          ),
          BottomNavigationBarItem(
            icon: _buildConnectionIconWithBadge(active: false),
            activeIcon: _buildConnectionIconWithBadge(active: true),
            label: 'nav_create'.tr(),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.list_outlined),
            activeIcon: const Icon(Icons.list),
            label: 'nav_complaints'.tr(),
          ),
          BottomNavigationBarItem(
            icon: _buildAnnonceIconWithBadge(active: false),
            activeIcon: _buildAnnonceIconWithBadge(active: true),
            label: 'nav_annonces'.tr(),
          ),
          BottomNavigationBarItem(
            icon: _buildProfilIconWithBadge(active: false),
            activeIcon: _buildProfilIconWithBadge(active: true),
            label: 'nav_profile'.tr(),
          ),
        ],
      ),
    );
  }

  
  Widget _buildConnectionIconWithBadge({required bool active}) {
    final icon = Icon(
      active ? Icons.electrical_services : Icons.electrical_services_outlined,
    );

    final userId = _auth.currentUser?.uid;
    if (userId == null) return icon;

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('connection_requests')
          .where('userId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          print('Erreur demandes de raccordement: ${snapshot.error}');
          return icon;
        }

        if (!snapshot.hasData) return icon;

        final allRequests = snapshot.data!.docs;

        final unseenCount = allRequests.where((doc) {
          return (doc['statusSeen'] ?? true) == false;
        }).length;

        if (unseenCount == 0) return icon;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            icon,
            Positioned(
              right: -6,
              top: -4,
              child: Container(
                padding: const EdgeInsets.all(3),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    unseenCount > 99 ? '99+' : '$unseenCount',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  
  Widget _buildProfilIconWithBadge({required bool active}) {
    final icon = Icon(
      active ? Icons.account_circle : Icons.account_circle_outlined,
    );

    final userId = _auth.currentUser?.uid;
    if (userId == null) return icon;

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          print('Erreur notifications: ${snapshot.error}');
          return icon;
        }

        if (!snapshot.hasData) return icon;

        final allNotifications = snapshot.data!.docs;

        final unreadCount = allNotifications.where((doc) {
          return (doc['read'] ?? false) == false;
        }).length;

        if (unreadCount == 0) return icon;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            icon,
            Positioned(
              right: -6,
              top: -4,
              child: Container(
                padding: const EdgeInsets.all(3),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    unreadCount > 99 ? '99+' : '$unreadCount',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  
  Widget _buildAnnonceIconWithBadge({required bool active}) {
    final icon = Icon(
      active ? Icons.notifications : Icons.notifications_outlined,
    );

    final userId = _auth.currentUser?.uid;
    if (userId == null) return icon;

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('announcements')
          .where('userId', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          print('Erreur annonces: ${snapshot.error}');
          return icon;
        }

        if (!snapshot.hasData) return icon;

        final allAnnouncements = snapshot.data!.docs;

        final unseenCount = allAnnouncements.where((doc) {
          return (doc['seen'] ?? false) == false;
        }).length;

        if (unseenCount == 0) return icon;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            icon,
            Positioned(
              right: -6,
              top: -4,
              child: Container(
                padding: const EdgeInsets.all(3),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    unseenCount > 99 ? '99+' : '$unseenCount',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  
  Widget _buildPage0() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [_lightBlueBg, Colors.white],
        ),
      ),
      child: RefreshIndicator(
        color: _blueSonelgaz,
        onRefresh: () async => _rafraichirStats(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'greeting'.tr(namedArgs: {
                  'name': _userName.isEmpty ? 'user'.tr() : _userName,
                }),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _blueSonelgaz,
                ),
              ),
              const SizedBox(height: 20),

              Container(
  width: double.infinity,
  decoration: BoxDecoration(
    gradient: const LinearGradient(
      colors: [_blueSonelgaz, Color(0xFF0052CC)],
    ),
    borderRadius: BorderRadius.circular(12),
    boxShadow: [
      BoxShadow(
        color: _blueSonelgaz.withValues(alpha: 0.3),
        blurRadius: 8,
        offset: const Offset(0, 4),
      ),
    ],
  ),
  child: ElevatedButton.icon(
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const CreateComplaintScreen(),
        ),
      ).then((_) => _rafraichirStats());
    },
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.transparent,
      shadowColor: Colors.transparent,
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    icon: const Icon(Icons.add_outlined, color: Colors.white),
    label: Text(
      'file_complaint'.tr(),
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    ),
  ),
),
              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _blueSonelgaz.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: ElevatedButton.icon(
                  onPressed: _gererTapRaccordement,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon:
                      const Icon(Icons.electrical_services, color: _blueSonelgaz),
                  label: Text(
                    'connection_request'.tr(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _blueSonelgaz,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              FutureBuilder<Map<String, int>>(
                future: _statsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation(_blueSonelgaz),
                        ),
                      ),
                    );
                  }

                  final stats = snapshot.data ?? {};

                  return GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _StatCard(
                        'stat_total'.tr(),
                        stats['total'] ?? 0,
                        Icons.list_alt,
                        Colors.blue,
                      ),
                      _StatCard(
                        'stat_pending'.tr(),
                        stats['pending'] ?? 0,
                        Icons.hourglass_empty,
                        Colors.amber,
                      ),
                      _StatCard(
                        'stat_in_progress'.tr(),
                        stats['inProgress'] ?? 0,
                        Icons.refresh,
                        Colors.orange,
                      ),
                      _StatCard(
                        'stat_resolved'.tr(),
                        stats['resolved'] ?? 0,
                        Icons.check_circle,
                        Colors.green,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),

              Text(
                'recent_complaints'.tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _blueSonelgaz,
                ),
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<Complaint>>(
                stream: _complaintService.getUserComplaintsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation(_blueSonelgaz),
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'error_loading_complaints'.tr(),
                        style: const TextStyle(color: Colors.red),
                      ),
                    );
                  }

                  final complaints = snapshot.data ?? [];

                  if (complaints.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 48,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'no_complaints'.tr(),
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: complaints.length > 3 ? 3 : complaints.length,
                    itemBuilder: (context, index) {
                      return _buildComplaintCard(complaints[index]);
                    },
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage1() {
    return const MyConnectionRequestsScreen();
  }

  Widget _buildPage2() {
    return const ComplaintsListScreen();
  }

  Widget _buildPage3() {
    return const AnnouncementsScreen();
  }

  Widget _buildPage4() {
    return const ClientProfileScreen();
  }

  Widget _buildComplaintCard(Complaint complaint) {
    final statusColor = _getStatusColor(complaint.status);
    final emoji = _getStatusEmoji(complaint.status);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ComplaintDetailsScreen(complaint: complaint),
          ),
        ).then((_) {
          _rafraichirStats();
        });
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
                      child: Text(
                        complaint.id,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _blueSonelgaz,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '$emoji ${statusLabel(complaint.status)}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  complaint.category,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  complaint.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                    height: 1.4,
                  ),
                ),

                if (complaint.canBeModified) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.edit_calendar,
                          size: 13, color: _blueSonelgaz),
                      const SizedBox(width: 4),
                      Text(
                        'edit_time_remaining'.tr(namedArgs: {
                          'h': '${complaint.heuresRestantes}',
                          'm': '${complaint.minutesRestantes}',
                        }),
                        style: const TextStyle(
                          fontSize: 10,
                          color: _blueSonelgaz,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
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

  String _getStatusEmoji(String status) {
    switch (status) {
      case 'Attente':
        return '⏳';
      case 'En Cours':
        return '🔄';
      case 'Résolue':
        return '✅';
      case 'Rejetée':
        return '❌';
      default:
        return '📋';
    }
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;

  const _StatCard(this.title, this.count, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF003DA5),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String statusLabel(String status) {
  switch (status) {
    case 'Attente':
      return 'Attente';
    case 'En Cours':
      return 'En Cours';
    case 'Résolue':
      return 'Résolue';
    case 'Rejetée':
      return 'Rejetée';
    default:
      return status;
  }
}