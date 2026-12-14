import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:easy_localization/easy_localization.dart';






@pragma('vm:entry-point')
Future<void> backgroundMessageHandler(RemoteMessage message) async {
  
  
  
  print('Notification reçue en arrière-plan: ${message.messageId}');
}

class NotificationService {
  
  static final NotificationService _instance =
      NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  
  static const String _canalId = 'sonelgaz_canal_principal';

  
  
  String get _canalNom => 'notification_channel_name'.tr();
  String get _canalDescription => 'notification_channel_description'.tr();

  
  
  Function(Map<String, dynamic> data)? onNotificationTap;

  
  Future<void> initialize() async {
    try {
      
      await _demanderPermission();

      
      await _configurerNotificationsLocales();

      
      await _enregistrerToken();

      
      await _messaging.subscribeToTopic('annonces');
      print('Abonné au topic annonces');

      
      _configurerListeners();
    } catch (e) {
      print('Erreur initialisation notifications: $e');
    }
  }

  
  Future<void> _demanderPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    print('Permission notifications: ${settings.authorizationStatus}');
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

    final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(canal);
  }

  
  Future<void> _enregistrerToken() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final token = await _messaging.getToken();
    if (token == null) return;

    print('Token FCM: $token');

    await _firestore.collection('users').doc(userId).update({
      'fcmToken': token,
      'fcmTokenUpdatedAt': Timestamp.now(),
    });

    
    _messaging.onTokenRefresh.listen((newToken) async {
      final uid = _auth.currentUser?.uid;
      if (uid != null) {
        await _firestore.collection('users').doc(uid).update({
          'fcmToken': newToken,
          'fcmTokenUpdatedAt': Timestamp.now(),
        });
        print('Token FCM mis à jour');
      }
    });
  }

  
  void _configurerListeners() {
    
    
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Notification reçue (premier plan): ${message.messageId}');
      _afficherNotificationLocale(message);
    });

    
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('Notification tapée (arrière-plan): ${message.messageId}');
      _traiterTapDepuisMessage(message);
    });

    
    _messaging.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        print('App ouverte depuis notif (terminée): ${message.messageId}');
        _traiterTapDepuisMessage(message);
      }
    });
  }

  
  Future<void> _afficherNotificationLocale(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final androidDetails = AndroidNotificationDetails(
      _canalId,
      _canalNom,
      channelDescription: _canalDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    
    final payload = _encoderData(message.data);

    
    
    final titre = notification.title ?? 'notification_default_title'.tr();
    final corps = notification.body ?? 'notification_default_body'.tr();

    await _localNotifications.show(
      notification.hashCode,
      titre,
      corps,
      NotificationDetails(android: androidDetails),
      payload: payload,
    );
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

  
  
  String _encoderData(Map<String, dynamic> data) {
    return data.entries.map((e) => '${e.key}=${e.value}').join(';');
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
        await _firestore.collection('users').doc(userId).update({
          'fcmToken': FieldValue.delete(),
        });
      }
      await _messaging.unsubscribeFromTopic('annonces');
      await _messaging.deleteToken();
    } catch (e) {
      print('Erreur nettoyage notifications: $e');
    }
  }
}