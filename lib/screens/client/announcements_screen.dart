import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/announcement.dart';
import '../../services/announcement_service.dart';
import 'package:lottie/lottie.dart';

enum _AnnouncementFilter { all, unread, read }

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({Key? key}) : super(key: key);

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);
  static const Color _lightGrayBg = Color(0xFFF5F5F5);

  final AnnouncementService _service = AnnouncementService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  _AnnouncementFilter _selectedFilter = _AnnouncementFilter.all;

  @override
  Widget build(BuildContext context) {
    final userId = _auth.currentUser?.uid;

    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        elevation: 0,
        leading: const SizedBox.shrink(),
        title: Text('annonces_title'.tr()),
        automaticallyImplyLeading: false,
        centerTitle: false,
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
                  'user_not_logged'.tr(),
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
                    child: StreamBuilder<List<Announcement>>(
                      stream: _service.getAnnouncementsForUser(userId),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  _blueSonelgaz),
                            ),
                          );
                        }

                        if (snapshot.hasError) {
                          print('Erreur stream annonces: ${snapshot.error}');
                          return Center(
                            child: Text(
                              'load_error'.tr(),
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          );
                        }
if (!snapshot.hasData || snapshot.data!.isEmpty) {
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

                        final all = snapshot.data ?? [];

                        
                        final announcements = all.where((announcement) {
                          switch (_selectedFilter) {
                            case _AnnouncementFilter.unread:
                              return !announcement.userRead;
                            case _AnnouncementFilter.read:
                              return announcement.userRead;
                            case _AnnouncementFilter.all:
                              return true;
                          }
                        }).toList();

                       if (announcements.isEmpty) {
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

                        return ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: announcements.length,
                          itemBuilder: (context, index) {
                            return _buildAnnouncementCard(
                              announcements[index],
                              userId,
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
      child: SegmentedButton<_AnnouncementFilter>(
        segments: [
          ButtonSegment(
            value: _AnnouncementFilter.unread,
            label: _buildSegmentLabel(
                null, 'unread'.tr(), _selectedFilter == _AnnouncementFilter.unread),
          ),
          ButtonSegment(
            value: _AnnouncementFilter.read,
            label: _buildSegmentLabel(
                null, 'read'.tr(), _selectedFilter == _AnnouncementFilter.read),
          ),
          ButtonSegment(
            value: _AnnouncementFilter.all,
            label: _buildSegmentLabel(
                null, 'all_f'.tr(), _selectedFilter == _AnnouncementFilter.all),
          ),
        ],
        selected: {_selectedFilter},
        onSelectionChanged: (Set<_AnnouncementFilter> newSelection) {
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
            Icons.campaign_outlined,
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

  Widget _buildAnnouncementCard(Announcement announcement, String userId) {
    final timeAgo = _getTimeAgo(announcement.createdAt);

    return GestureDetector(
      onTap: () => _openAnnouncementDetail(announcement, userId),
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
              color: announcement.userRead
                  ? Colors.grey.shade200
                  : _blueSonelgaz,
              width: announcement.userRead ? 1 : 1.8,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: announcement.userRead
                  ? Colors.white
                  : _blueSonelgaz.withOpacity(0.04),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _blueSonelgaz.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _blueSonelgaz.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.campaign_outlined,
                    color: _blueSonelgaz,
                    size: 20,
                  ),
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
                              announcement.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: _blueSonelgaz,
                                overflow: TextOverflow.ellipsis,
                              ),
                              maxLines: 1,
                            ),
                          ),
                          if (!announcement.userRead)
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
                        '${announcement.category}, ${announcement.displayDate}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),

                      
                      Text(
                        announcement.content,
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
    );
  }

  
  void _openAnnouncementDetail(
      Announcement announcement, String userId) async {
    
    if (!announcement.userRead) {
      await _service.markAsRead(announcement.id, userId);
    }

    if (!mounted) return;

    final timeAgo = _getTimeAgo(announcement.createdAt);

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'announcement_detail'.tr(),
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
                              color: _blueSonelgaz.withOpacity(0.1),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _blueSonelgaz.withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.campaign_outlined,
                              color: _blueSonelgaz,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  announcement.title,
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
                      Text(
                        '${announcement.category}, ${announcement.displayDate}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _lightGrayBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          announcement.content,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade800,
                            height: 1.5,
                          ),
                        ),
                      ),
                      if (announcement.expiryDate != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_today,
                                  size: 14, color: Colors.orange.shade700),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'expires_on'.tr(args: [announcement.displayExpiryDate!]),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.orange.shade700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                            style: const TextStyle(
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
}