import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login.dart';
import '../client/clientHomePage.dart';
import '../superadmin/super_admin_dashboard.dart';
import '../../services/notification_service.dart';
import '../../services/complaint_status_watcher.dart';
import '../admin/admin_dashboard.dart';




class AuthWrapper extends StatelessWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  Future<Map<String, dynamic>?> _getCurrentUserData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!doc.exists) return null;

    final userData = doc.data();

    
    
    
    if (userData != null &&
        userData['isBlocked'] != true &&
        userData['isVerified'] == true &&
        (userData['role'] ?? 'client') == 'client') {
      await NotificationService().initialize();

      
      
      ComplaintStatusWatcher().start();
    }

    return userData;
  }

  Widget _getHomeScreenByRole(String role) {
    
    if (role == 'superadmin') {
      return const AdminDashboardScreen();
    } else if (role == 'admin') {
      return const Admin();
    } else {
      return const HomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _getCurrentUserData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final userData = snapshot.data;

        
        if (userData == null ||
            userData['isBlocked'] == true ||
            userData['isVerified'] != true) {
          
          
          ComplaintStatusWatcher().stop();
          return const LoginScreen();
        }

        
        final role = userData['role'] ?? 'client';
        return _getHomeScreenByRole(role);
      },
    );
  }
}