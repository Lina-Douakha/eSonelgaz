import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lottie/lottie.dart';

enum _NotifFilter { all, unread, read }

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);
  static const Color _lightGrayBg = Color(0xFFF5F5F5);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  _NotifFilter _selectedFilter = _NotifFilter.all;

  @override
  Widget build(BuildContext context) {
    final userId = _auth.currentUser?.uid;

    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('notifications_title'.tr()),
        automaticallyImplyLeading: false,
        actions: [
          PopupMenuButton(
            onSelected: (value) {
              if (value == 'clear_all') {
                _clearAllNotifications(userId);
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                value: 'clear_all',
                child: Row(
                  children: [
                    const Icon(Icons.delete_outline, color: Colors.red),
                    const SizedBox(width: 8),
                    Text('clear_all'.tr()),
                  ],
                ),
              ),
            ],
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
        child: userId == null
            ? Center(
                child: Text(
                  'user_not_authenticated'.tr(),
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: _buildFilterSegment(),
                  ),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      
                      
                      stream: _firestore
                          .collection('notifications')
                          .where('userId', isEqualTo: userId)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  _blueSonelgaz),
                            ),
                          );
                        }

                        if (snapshot.hasError) {
                          print(
                              'Erreur stream notifications: ${snapshot.error}');
                          return Center(
                            child: Text(
                              'notifications_load_error'.tr(),
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          );
                        }
if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 200,
          height: 200,
          child: Lottie.asset(
            'assets/animation/empty.json',
            repeat: true,
            reverse: false,
          ),
        ),
        
      ],
    ),
  );
}

                        
                        final allDocs = snapshot.data!.docs.toList()
                          ..sort((a, b) {
                            final aData = a.data() as Map<String, dynamic>;
                            final bData = b.data() as Map<String, dynamic>;
                            final aDate = aData['createdAt'] is Timestamp
                                ? (aData['createdAt'] as Timestamp).toDate()
                                : DateTime.now();
                            final bDate = bData['createdAt'] is Timestamp
                                ? (bData['createdAt'] as Timestamp).toDate()
                                : DateTime.now();
                            return bDate.compareTo(aDate);
                          });

                        
                        final notifications = allDocs.where((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final read = data['read'] ?? false;
                          switch (_selectedFilter) {
                            case _NotifFilter.unread:
                              return read == false;
                            case _NotifFilter.read:
                              return read == true;
                            case _NotifFilter.all:
                              return true;
                          }
                        }).toList();

                        if (notifications.isEmpty) {
                          final message = _selectedFilter == _NotifFilter.unread
                              ? 'notifications_empty_unread'.tr()
                              : 'notifications_empty_read'.tr();
                          return _buildEmptyState(message, '');
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: notifications.length,
                          itemBuilder: (context, index) {
                            final doc = notifications[index];
                            final data = doc.data() as Map<String, dynamic>;

                            return _buildNotificationCard(
                              data: data,
                              docId: doc.id,
                            );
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

  
  Widget _buildFilterSegment() {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<_NotifFilter>(
        segments: [
          ButtonSegment(
            value: _NotifFilter.all,
            label: _buildSegmentLabel(
                null, 'all_f'.tr(), _selectedFilter == _NotifFilter.all),
          ),
          ButtonSegment(
            value: _NotifFilter.unread,
            label: _buildSegmentLabel(
                null, 'unread'.tr(), _selectedFilter == _NotifFilter.unread),
          ),
          ButtonSegment(
            value: _NotifFilter.read,
            label: _buildSegmentLabel(
                null, 'read'.tr(), _selectedFilter == _NotifFilter.read),
          ),
        ],
        selected: {_selectedFilter},
        onSelectionChanged: (Set<_NotifFilter> newSelection) {
          setState(() {
            _selectedFilter = newSelection.first;
          });
        },
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: _blueSonelgaz,
          selectedForegroundColor: Colors.white,
          foregroundColor: _blueSonelgaz,
          side: BorderSide(color: _blueSonelgaz.withOpacity(0.4)),
        ),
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
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotificationCard({
    required Map<String, dynamic> data,
    required String docId,
  }) {
    final title = data['title'] ?? 'notification_default_title'.tr();
    final message = data['message'] ?? '';
    final type = data['type'] ?? 'info';
    final read = data['read'] ?? false;
    final createdAt = data['createdAt'] is Timestamp
        ? (data['createdAt'] as Timestamp).toDate()
        : DateTime.now();

    final color = _getNotificationColor(type);
    final icon = _getNotificationIcon(type);
    final timeAgo = _getTimeAgo(createdAt);

    return Dismissible(
      key: ValueKey(docId),
      onDismissed: (_) {
        _firestore.collection('notifications').doc(docId).delete();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('notification_deleted'.tr()),
            duration: Duration(seconds: 2),
          ),
        );
      },
      background: Container(
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: GestureDetector(
        
        onTap: () {
          if (!read) {
            _markAsRead(docId);
          }
          _showNotificationDetail(
            data: data,
            docId: docId,
            color: color,
            icon: icon,
            timeAgo: timeAgo,
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              
              
              side: BorderSide(
                color: read ? Colors.grey.shade200 : _blueSonelgaz,
                width: read ? 1 : 1.8,
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: read ? Colors.white : _blueSonelgaz.withOpacity(0.04),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 12),

                  
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: _blueSonelgaz,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                maxLines: 1,
                              ),
                            ),
                            if (!read)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: _blueSonelgaz,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),

                        
                        Text(
                          message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),

                        
                        Text(
                          timeAgo,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                            fontWeight: FontWeight.w500,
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
    );
  }

  
  void _showNotificationDetail({
    required Map<String, dynamic> data,
    required String docId,
    required Color color,
    required IconData icon,
    required String timeAgo,
  }) {
    final title = data['title'] ?? 'notification_default_title'.tr();
    final message = data['message'] ?? '';
    final createdAt = data['createdAt'] is Timestamp
        ? (data['createdAt'] as Timestamp).toDate()
        : DateTime.now();

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'notification_detail'.tr(),
      barrierColor: Colors.black.withOpacity(0.5),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, anim1, anim2) {
        return const SizedBox.shrink();
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: Curves.easeOutBack.transform(anim1.value).clamp(0.0, 1.0),
          child: Opacity(
            opacity: anim1.value.clamp(0.0, 1.0),
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: MediaQuery.of(context).size.width * 0.88,
                  constraints: const BoxConstraints(maxWidth: 420),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: color.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Icon(icon, color: color, size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: _blueSonelgaz,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  timeAgo,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _lightGrayBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          message,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade800,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _getFullDate(createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _blueSonelgaz,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'close'.tr(),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _markAsRead(String notificationId) async {
    try {
      await _firestore
          .collection('notifications')
          .doc(notificationId)
          .update({'read': true});
    } catch (e) {
      print('Erreur marquage notification: $e');
    }
  }

  Future<void> _clearAllNotifications(String? userId) async {
    if (userId == null) return;

    try {
      final snapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .get();

      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('notifications_all_deleted'.tr()),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('error_with_msg'.tr(namedArgs: {'msg': '$e'}))),
        );
      }
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'status_change':
        return Icons.edit_note;
      case 'new_comment':
        return Icons.message;
      case 'escalation':
        return Icons.priority_high;
      default:
        return Icons.notifications;
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'status_change':
        return Colors.blue;
      case 'new_comment':
        return _orangeSonelgaz;
      case 'escalation':
        return Colors.red;
      default:
        return _blueSonelgaz;
    }
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'just_now'.tr();
    } else if (difference.inMinutes < 60) {
      return 'minutes_ago'.tr(namedArgs: {'n': '${difference.inMinutes}'});
    } else if (difference.inHours < 24) {
      return 'hours_ago'.tr(namedArgs: {'n': '${difference.inHours}'});
    } else if (difference.inDays < 7) {
      return 'days_ago'.tr(namedArgs: {'n': '${difference.inDays}'});
    } else {
      return dateTime.toString().split(' ')[0];
    }
  }

  String _getFullDate(DateTime dateTime) {
    final mois = List.generate(12, (i) => 'month_${i + 1}'.tr());
    final h = dateTime.hour.toString().padLeft(2, '0');
    final m = dateTime.minute.toString().padLeft(2, '0');
    return 'date_full'.tr(namedArgs: {
      'd': '${dateTime.day}',
      'm': mois[dateTime.month - 1],
      'y': '${dateTime.year}',
      'h': h,
      'min': m,
    });
  }
}