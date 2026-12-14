import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';
import '../authenticate/login.dart';
import 'admin_settings_screen.dart';
import'audit.dart';
import'conditions.dart';
import 'config.dart';
import 'categories_management.dart';


 import 'admin_complaints_list_screen.dart';
 import 'admin_annonces_screen.dart';
 import 'admin_users_screen.dart';
import 'admin_connection_requests_screen.dart';
 import 'admin_stats_screen.dart';


enum _ViewMode { list, grid }

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AuthService _authService = AuthService();

  String _adminName = '';

  _ViewMode _viewMode = _ViewMode.list;


  @override
  void initState() {
    super.initState();
    _loadAdminName();
  }

  void _rafraichir() {
    if (!mounted) return;
    setState(() {
    });
  }

  Future<void> _loadAdminName() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final doc = await _firestore.collection('users').doc(userId).get();
      if (!mounted) return;

      if (doc.exists) {
        setState(() {
          _adminName = doc.data()?['name'] ?? doc.data()?['fullName'] ?? '';
        });
      }
    } catch (e) {
      print('Erreur chargement profil admin: $e');
    }
  }

  

  Future<void> _logout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('logout'.tr()),
        content: Text('logout_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'cancel'.tr(),
              style: const TextStyle(color: _blueSonelgaz),
            ),
          ),
          TextButton(
            onPressed: () async {
              await _authService.logout();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: Text(
              'logout'.tr(),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }


 

Widget _buildCriticalAlertsWidget() {
  print('🔍 _buildCriticalAlertsWidget() appelée');
  
  return StreamBuilder<QuerySnapshot>(
    stream: _firestore.collection('reclamations').snapshots(),
    builder: (context, complaintsSnapshot) {
      print('📊 COMPLAINTS StreamBuilder - State: ${complaintsSnapshot.connectionState}');
      print('   Has data: ${complaintsSnapshot.hasData}');
      print('   Has error: ${complaintsSnapshot.hasError}');
      if (complaintsSnapshot.hasError) {
        print('   Error: ${complaintsSnapshot.error}');
      }
      if (complaintsSnapshot.data != null) {
        print('   Docs count: ${complaintsSnapshot.data!.docs.length}');
      }
      
      return StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('users').snapshots(),
        builder: (context, usersSnapshot) {
          print('📊 USERS StreamBuilder - State: ${usersSnapshot.connectionState}');
          print('   Has data: ${usersSnapshot.hasData}');
          print('   Has error: ${usersSnapshot.hasError}');
          if (usersSnapshot.hasError) {
            print('   Error: ${usersSnapshot.error}');
          }
          if (usersSnapshot.data != null) {
            print('   Docs count: ${usersSnapshot.data!.docs.length}');
          }
          
          return StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('connection_requests').snapshots(),
            builder: (context, connectionsSnapshot) {
              print('📊 CONNECTIONS StreamBuilder - State: ${connectionsSnapshot.connectionState}');
              print('   Has data: ${connectionsSnapshot.hasData}');
              print('   Has error: ${connectionsSnapshot.hasError}');
              if (connectionsSnapshot.hasError) {
                print('   Error: ${connectionsSnapshot.error}');
              }
              if (connectionsSnapshot.data != null) {
                print('   Docs count: ${connectionsSnapshot.data!.docs.length}');
              }

              
              if (complaintsSnapshot.connectionState == ConnectionState.waiting ||
                  usersSnapshot.connectionState == ConnectionState.waiting ||
                  connectionsSnapshot.connectionState == ConnectionState.waiting) {
                print('⏳ Encore en attente de données...');
                return const SizedBox(
                  height: 80,
                  child: Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation(_blueSonelgaz),
                    ),
                  ),
                );
              }

              
              if (complaintsSnapshot.hasError) {
                print('❌ Erreur Complaints: ${complaintsSnapshot.error}');
                return Center(
                  child: Text('Erreur Complaints: ${complaintsSnapshot.error}'),
                );
              }
              if (usersSnapshot.hasError) {
                print('❌ Erreur Users: ${usersSnapshot.error}');
                return Center(
                  child: Text('Erreur Users: ${usersSnapshot.error}'),
                );
              }
              if (connectionsSnapshot.hasError) {
                print('❌ Erreur Connections: ${connectionsSnapshot.error}');
                return Center(
                  child: Text('Erreur Connections: ${connectionsSnapshot.error}'),
                );
              }

              
              int pendingComplaints = 0;
              int resolvedComplaints = 0;
              int totalComplaints = 0;

              print('\n🔍 === PARSING COMPLAINTS ===');
              try {
                final complaintsDocs = complaintsSnapshot.data?.docs ?? [];
                print('   Total docs: ${complaintsDocs.length}');
                
                for (int i = 0; i < complaintsDocs.length; i++) {
                  final doc = complaintsDocs[i];
                  final data = doc.data();
                  
                  print('   Doc $i: id=${doc.id}');
                  print('      data == null: ${data == null}');
                  
                  if (data == null) continue;
                  
                  print('      Keys: ${(data as Map).keys.toList()}');
                  print('      status: ${data['status']}');
                  print('      isDeleted: ${data['isDeleted']}');
                  
                  if (data['isDeleted'] == true) {
                    print('      → Ignorée (supprimée)');
                    continue;
                  }
                  
                  totalComplaints++;
                  
                  final status = (data['status'] as String?)?.trim() ?? 'Attente';
                  print('      → Status après trim: "$status"');
                  
                  if (status == 'Attente') {
                    pendingComplaints++;
                    print('      → Comptée comme ATTENTE');
                  }
                  if (status == 'Résolue') {
                    resolvedComplaints++;
                    print('      → Comptée comme RÉSOLUE');
                  }
                }
              } catch (e) {
                print('❌ Exception dans COMPLAINTS: $e');
                print('   Stack: ${StackTrace.current}');
              }
              print('   Résultat: pending=$pendingComplaints, resolved=$resolvedComplaints, total=$totalComplaints\n');

              
              int blockedUsers = 0;

              print('🔍 === PARSING USERS ===');
              try {
                final usersDocs = usersSnapshot.data?.docs ?? [];
                print('   Total docs: ${usersDocs.length}');
                
                for (int i = 0; i < usersDocs.length; i++) {
                  final doc = usersDocs[i];
                  final data = doc.data();
                  
                  print('   Doc $i: id=${doc.id}');
                  print('      data == null: ${data == null}');
                  
                  if (data == null) continue;
                  
                  print('      Keys: ${(data as Map).keys.toList()}');
                  print('      isBlocked: ${data['isBlocked']}');
                  print('      isDeleted: ${data['isDeleted']}');
                  
                  if (data['isDeleted'] == true) {
                    print('      → Ignoré (supprimé)');
                    continue;
                  }
                  
                  if (data['isBlocked'] == true) {
                    blockedUsers++;
                    print('      → Compté comme BLOQUÉ');
                  }
                }
              } catch (e) {
                print('❌ Exception dans USERS: $e');
              }
              print('   Résultat: blocked=$blockedUsers\n');

              
              int pendingConnections = 0;

              print('🔍 === PARSING CONNECTIONS ===');
              try {
                final connectionsDocs = connectionsSnapshot.data?.docs ?? [];
                print('   Total docs: ${connectionsDocs.length}');
                
                for (int i = 0; i < connectionsDocs.length; i++) {
                  final doc = connectionsDocs[i];
                  final data = doc.data();
                  
                  print('   Doc $i: id=${doc.id}');
                  print('      data == null: ${data == null}');
                  
                  if (data == null) continue;
                  
                  print('      Keys: ${(data as Map).keys.toList()}');
                  print('      status: ${data['status']}');
                  
                  final status = (data['status'] as String?)?.trim() ?? 'Dossier reçu';
                  print('      → Status après trim: "$status"');
                  
                  if (status == 'Dossier reçu') {
                    pendingConnections++;
                    print('      → Comptée comme EN ATTENTE');
                  }
                }
              } catch (e) {
                print('❌ Exception dans CONNECTIONS: $e');
              }
              print('   Résultat: pending=$pendingConnections\n');

              
              final resolutionRate = totalComplaints > 0 
                  ? ((resolvedComplaints / totalComplaints) * 100).toStringAsFixed(0)
                  : '0';

              print('✅ ===== RÉSUMÉ FINAL =====');
              print('   Pending Complaints: $pendingComplaints');
              print('   Blocked Users: $blockedUsers');
              print('   Pending Connections: $pendingConnections');
              print('   Resolution Rate: $resolutionRate%');
              print('   Total Complaints: $totalComplaints');
              print('============================\n');

              
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'dashboard_critical_alerts'.tr(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _blueSonelgaz,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 4,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.1,
                      children: [
                        _buildAlertItem(
                          label: 'dashboard_alert_pending'.tr(),
                          value: pendingComplaints.toString(),
                          icon: Icons.hourglass_bottom,
                          color: pendingComplaints > 10 ? Colors.red : Colors.orange,
                          highlight: pendingComplaints > 10,
                        ),
                        _buildAlertItem(
                          label: 'dashboard_alert_blocked'.tr(),
                          value: blockedUsers.toString(),
                          icon: Icons.block,
                          color: blockedUsers > 5 ? Colors.red : Colors.orange,
                          highlight: blockedUsers > 5,
                        ),
                        _buildAlertItem(
                          label: 'dashboard_alert_rate'.tr(),
                          value: '$resolutionRate%',
                          icon: Icons.trending_up,
                          color: Colors.green,
                          highlight: false,
                        ),
                        _buildAlertItem(
                          label: 'dashboard_alert_connections'.tr(),
                          value: pendingConnections.toString(),
                          icon: Icons.electric_bolt,
                          color: pendingConnections > 20 ? Colors.red : Colors.amber,
                          highlight: pendingConnections > 20,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    },
  );
}





  Widget _buildAlertItem({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required bool highlight,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: highlight ? color.withOpacity(0.1) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlight ? color : Colors.grey.shade200,
          width: highlight ? 1.5 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
  
  
  Widget _buildViewToggle() {
    Widget buildButton({
      required IconData icon,
      required _ViewMode mode,
    }) {
      final bool isSelected = _viewMode == mode;
      return InkWell(
        onTap: () {
          if (_viewMode != mode) {
            setState(() => _viewMode = mode);
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isSelected ? _blueSonelgaz : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 20,
            color: isSelected ? Colors.white : Colors.grey.shade600,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          buildButton(icon: Icons.view_list_rounded, mode: _ViewMode.list),
          const SizedBox(width: 2),
          buildButton(icon: Icons.grid_view_rounded, mode: _ViewMode.grid),
        ],
      ),
    );
  }

void _openSettings() async {
  final result = await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const AdminSettingsScreen(),
    ),
  );
  
  
  if (result == true) {
    _loadAdminName();
    _rafraichir();
  }
}
 @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      backgroundColor: _blueSonelgaz,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Text('dashboard_title'.tr()),
      automaticallyImplyLeading: false,
     actions: [
  IconButton(
    icon: const Icon(Icons.settings),
    tooltip: 'settings'.tr(),
    onPressed: _openSettings,
  ),
  IconButton(
    icon: const Icon(Icons.logout),
    tooltip: 'logout'.tr(),
    onPressed: _logout,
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
      child: RefreshIndicator(
        color: _blueSonelgaz,
        onRefresh: () async => _rafraichir(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              _buildCriticalAlertsWidget(),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'auth_email_greeting'.tr(args: [_adminName.isEmpty ? 'Admin' : _adminName]),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _blueSonelgaz,
                      ),
                    ),
                  ),
                  _buildViewToggle(),
                ],
              ),
              const SizedBox(height: 4),
              
              const SizedBox(height: 20),

              
              Text(
                'management'.tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _blueSonelgaz,
                ),
              ),
              const SizedBox(height: 12),
              _buildGestionSection(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    ),
  );
} Widget _buildGestionSection() {
    final actions = [
       _ActionItem(
  title: 'titlelog'.tr(),           
  subtitle: 'subtitle'.tr(),     
  icon: Icons.stacked_bar_chart,
  onTap: () async {
    
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez vous connecter')),
      );
      return;
    }

    
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final role = userDoc.get('role') ?? 'client';

    
    if (role != 'superadmin') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Accès refusé: Admin requis'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    
    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SuperAdminAuditPage(
            superAdminId: user.uid,
          ),
        ),
      );
    }
  },
),




       _ActionItem(
        title: 'detailed_stats'.tr(),
        subtitle: 'detailed_stats_desc'.tr(),
        icon: Icons.bar_chart,
          onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminStatsScreen(),
      ),
    );
  },
      ),
     _ActionItem(
  title: 'manage_complaints'.tr(),
  subtitle: 'manage_complaints_desc'.tr(),
  icon: Icons.assignment,
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminComplaintsListScreen(),
      ),
    );
  },
),
      
      _ActionItem(
        title: 'manage_users'.tr(),
        subtitle: 'manage_users_desc'.tr(),
        icon: Icons.people_outline,
          onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminUsersScreen(),
      ),
    );
  },
   ),
      _ActionItem(
        title: 'connection_requests'.tr(),
        subtitle: 'connection_requests_desc'.tr(),
        icon: Icons.electrical_services,
          onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ConnectionRequestsAdminScreen(),
      ),
    );
  },
      ),
     _ActionItem(
        title: 'manage_announcements'.tr(),
        subtitle: 'manage_announcements_desc'.tr(),
        icon: Icons.campaign,
        onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminAnnoncesScreen(),
      ),
    );
  },
      ),
     
  _ActionItem(
  title: 'manage_conditions'.tr(),
  subtitle: 'conditions_use_desc'.tr(),
  icon: Icons.feed_outlined,
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminConditionsPage (),
      ),
    );
  },
),

     _ActionItem(
  title: 'manage_categories'.tr(),
  subtitle: 'manage_categories_desc'.tr(),
  icon: Icons.category,
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminCategoriesScreen(),
      ),
    );
  },
),
    _ActionItem(
title: 'config_dashboard_title'.tr(),
subtitle: 'config_dashboard_subtitle'.tr(),
  icon: Icons.dns_outlined,
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ConfigAdminPage(),
      ),
    );
  },
),
    ];

    if (_viewMode == _ViewMode.grid) {
      return GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 0.95,
        children: actions
            .map((a) => _buildAdminActionCard(context, item: a, isGrid: true))
            .toList(),
      );
    }

    return Column(
      children: actions
          .map((a) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child:
                    _buildAdminActionCard(context, item: a, isGrid: false),
              ))
          .toList(),
    );
  }

  Widget _buildAdminActionCard(
    BuildContext context, {
    required _ActionItem item,
    required bool isGrid,
  }) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    final card = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: item.onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.all(isGrid ? 14.0 : (isSmallScreen ? 14.0 : 18.0)),
            child: isGrid
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _blueSonelgaz.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(item.icon, color: _blueSonelgaz, size: 22),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2D3142),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.subtitle,
                        style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _blueSonelgaz.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          item.icon,
                          color: _blueSonelgaz,
                          size: isSmallScreen ? 22 : 26,
                        ),
                      ),
                      SizedBox(width: isSmallScreen ? 14 : 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item.title,
                              style: TextStyle(
                                fontSize: isSmallScreen ? 14 : 16,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF2D3142),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.subtitle,
                              style: TextStyle(
                                fontSize: isSmallScreen ? 11 : 12,
                                color: Colors.grey[600],
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward,
                        color: _orangeSonelgaz.withOpacity(0.8),
                        size: isSmallScreen ? 18 : 22,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );

    return card;
  }



}


class _ActionItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  _ActionItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
}


class _StatItem {
  final String title;
  final int count;
  final IconData icon;
  final Color color;

  _StatItem(this.title, this.count, this.icon, this.color);
}


class _StatCard extends StatelessWidget {
  final _StatItem item;
  final bool isGrid;

  const _StatCard(this.item, {required this.isGrid});

  @override
  Widget build(BuildContext context) {
    final iconBadge = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: item.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(item.icon, color: item.color, size: 24),
    );

    final decoration = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.grey.shade200, width: 1),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.05),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ],
    );

    if (isGrid) {
      return Container(
        decoration: decoration,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            iconBadge,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.count}',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF003DA5),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.title,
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

    return Container(
      decoration: decoration,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          iconBadge,
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              item.title,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            '${item.count}',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF003DA5),
            ),
          ),
        ],
      ),
    );
  }
}