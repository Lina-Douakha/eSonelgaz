import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:easy_localization/easy_localization.dart';






class AnnonceNotificationService {
  
  static final AnnonceNotificationService _instance =
      AnnonceNotificationService._internal();
  factory AnnonceNotificationService() => _instance;
  AnnonceNotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  
  static const String _canalId = 'sonelgaz_canal_annonces';

  String get _canalNom => 'notification_channel_name'.tr();
  String get _canalDescription => 'notification_channel_description'.tr();

  
  Function(RemoteMessage message)? onAnnonceReceived;

  
  Function(Map<String, dynamic> data)? onNotificationTap;

  bool _initialized = false;

  
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      
      await _demanderPermission();

      
      await _configurerNotificationsLocales();
    } catch (e) {
      print('Erreur initialisation notifications annonces: $e');
    }

    
    
    
    try {
      await _enregistrerToken();
    } catch (e) {
      print('Erreur enregistrement token annonces: $e');
    }

    
    _configurerListeners();
  }

  
  Future<void> _demanderPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    print('Permission notifications annonces: ${settings.authorizationStatus}');
  }

  
  Future<void> _configurerNotificationsLocales() async {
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

  
  Future<void> _enregistrerToken() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final token = await _messaging.getToken();
    if (token == null) return;

    print('Token FCM annonces: $token');

    await _firestore.collection('announcements').doc(userId).set({
      'fcmToken': token,
      'fcmTokenUpdatedAt': Timestamp.now(),
    }, SetOptions(merge: true));

    _messaging.onTokenRefresh.listen((newToken) async {
      final uid = _auth.currentUser?.uid;
      if (uid != null) {
        await _firestore.collection('announcements').doc(uid).set({
          'fcmToken': newToken,
          'fcmTokenUpdatedAt': Timestamp.now(),
        }, SetOptions(merge: true));
        print('Token FCM annonces mis à jour');
      }
    });
  }

  
  void _configurerListeners() {
    
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final type = message.data['type'];
      if (type != 'new_announcement') return;

      print('Nouvelle annonce reçue (premier plan): ${message.messageId}');
      onAnnonceReceived?.call(message);
    });

    
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final type = message.data['type'];
      if (type != 'new_announcement') return;

      print('Notification annonce tapée (arrière-plan): ${message.messageId}');
      _traiterTapDepuisMessage(message);
    });

    
    _messaging.getInitialMessage().then((RemoteMessage? message) {
      if (message == null) return;
      final type = message.data['type'];
      if (type != 'new_announcement') return;

      print('App ouverte depuis notif annonce (terminée): ${message.messageId}');
      _traiterTapDepuisMessage(message);
    });
  }

  
  void _traiterTapDepuisMessage(RemoteMessage message) {
    if (onNotificationTap != null) {
      onNotificationTap!(message.data);
    }
  }

  void _traiterTap(String payload) {
    if (onNotificationTap != null) {
      onNotificationTap!(_decoderData(payload));
    }
  }

  
  Map<String, dynamic> _decoderData(String payload) {
    final map = <String, dynamic>{};
    for (final pair in payload.split(';')) {
      final parts = pair.split('=');
      if (parts.length == 2) map[parts[0]] = parts[1];
    }
    return map;
  }

  
  Future<void> nettoyer() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        await _firestore.collection('announcements').doc(userId).update({
          'fcmToken': FieldValue.delete(),
        });
      }
      await _messaging.deleteToken();
    } catch (e) {
      print('Erreur nettoyage notifications annonces: $e');
    }
  }
}