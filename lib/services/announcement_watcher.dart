import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:easy_localization/easy_localization.dart';
import '../services/announcement_service.dart';
import '../models/announcement.dart';









class AnnouncementWatcher {
  
  static final AnnouncementWatcher _instance =
      AnnouncementWatcher._internal();
  factory AnnouncementWatcher() => _instance;
  AnnouncementWatcher._internal();

  final AnnouncementService _service = AnnouncementService();
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<List<Announcement>>? _subscription;

  
  final Set<String> _knownIds = {};

  
  static const String _canalId = 'sonelgaz_canal_annonces';
  String get _canalNom => 'notification_channel_name'.tr();
  String get _canalDescription => 'notification_channel_description'.tr();

  bool _demarre = false;
  bool _premierPassage = true;

  
  Function(Announcement announcement)? onNewAnnouncement;

  
  Function(Map<String, dynamic> data)? onNotificationTap;

  
  
  Future<void> start(String userId) async {
    if (_demarre) {
      print('AnnouncementWatcher déjà démarré, on ignore');
      return;
    }
    _demarre = true;
    _premierPassage = true;
    _knownIds.clear();

    await _initNotificationsLocales();

    print('AnnouncementWatcher: démarrage de l\'écoute');

    _subscription = _service.getAnnouncementsForUser(userId).listen(
      (announcements) {
        
        
        
        if (_premierPassage) {
          for (final a in announcements) {
            _knownIds.add(a.id);
          }
          _premierPassage = false;
          return;
        }

        for (final a in announcements) {
          if (!_knownIds.contains(a.id)) {
            _knownIds.add(a.id);
            print('Nouvelle annonce détectée: ${a.id}');
            _afficherNotification(a);
            onNewAnnouncement?.call(a);
          }
        }
      },
      onError: (e) {
        print('Erreur AnnouncementWatcher: $e');
      },
    );
  }

  
  Future<void> _initNotificationsLocales() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        if (response.payload != null) {
          _traiterTap(response.payload!);
        }
      },
    );

    final canal = AndroidNotificationChannel(
      _canalId,
      _canalNom,
      description: _canalDescription,
      importance: Importance.high,
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(canal);
  }

  
  Future<void> _afficherNotification(Announcement announcement) async {
    final androidDetails = AndroidNotificationDetails(
      _canalId,
      _canalNom,
      channelDescription: _canalDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(
        announcement.content,
        contentTitle: announcement.title,
      ),
    );

    await _localNotifications.show(
      announcement.id.hashCode,
      announcement.title,
      announcement.content,
      NotificationDetails(android: androidDetails),
      payload: 'type=new_announcement;announcementId=${announcement.id}',
    );
  }

  
  void _traiterTap(String payload) {
    if (onNotificationTap == null) return;
    final map = <String, dynamic>{};
    for (final pair in payload.split(';')) {
      final parts = pair.split('=');
      if (parts.length == 2) map[parts[0]] = parts[1];
    }
    onNotificationTap!(map);
  }

  
  void stop() {
    print('AnnouncementWatcher: arrêt de l\'écoute');
    _subscription?.cancel();
    _subscription = null;
    _knownIds.clear();
    _demarre = false;
    _premierPassage = true;
  }
}