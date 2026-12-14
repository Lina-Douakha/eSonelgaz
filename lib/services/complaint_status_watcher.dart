import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:easy_localization/easy_localization.dart';
import '../services/complaint_service.dart';
import '../models/complaint.dart';







class ComplaintStatusWatcher {
  
  static final ComplaintStatusWatcher _instance =
      ComplaintStatusWatcher._internal();
  factory ComplaintStatusWatcher() => _instance;
  ComplaintStatusWatcher._internal();

  final ComplaintService _service = ComplaintService();
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<List<Complaint>>? _subscription;

  
  final Map<String, String> _lastKnownStatus = {};

  
  static const String _canalId = 'sonelgaz_canal_principal';
  static const String _canalNom = 'Notifications Sonelgaz';

  bool _demarre = false;

  
  
  void start() {
    if (_demarre) {
      print('ComplaintStatusWatcher déjà démarré, on ignore');
      return;
    }
    _demarre = true;
    _lastKnownStatus.clear();

    print('ComplaintStatusWatcher: démarrage de l\'écoute');

    _subscription = _service.getUserComplaintsStream().listen(
      (complaints) {
        for (final complaint in complaints) {
          final ancienStatut = _lastKnownStatus[complaint.id];

          
          
          if (ancienStatut == null) {
            _lastKnownStatus[complaint.id] = complaint.status;
            continue;
          }

          
          if (ancienStatut != complaint.status) {
            print(
                'Changement détecté ${complaint.id}: $ancienStatut -> ${complaint.status}');
            _afficherNotification(complaint);
          }

          _lastKnownStatus[complaint.id] = complaint.status;
        }
      },
      onError: (e) {
        print('Erreur ComplaintStatusWatcher: $e');
      },
    );
  }

  
  Future<void> _afficherNotification(Complaint complaint) async {
    final titre = 'complaint_notification_title'.tr(args: [complaint.id]);
    final message = _messagePourStatut(complaint.status);

    final androidDetails = AndroidNotificationDetails(
      _canalId,
      _canalNom,
      channelDescription:
          'Notifications de changement de statut et annonces',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      
      
      styleInformation: BigTextStyleInformation(
        message,
        contentTitle: titre,
      ),
    );

    await _localNotifications.show(
      complaint.id.hashCode,
      titre,
      message,
      NotificationDetails(android: androidDetails),
      payload: 'relatedReclamationId=${complaint.id}',
    );

    
    
    await _service.createNotification(
      userId: complaint.userId,
      title: titre,
      message: message,
      type: 'status_change',
      relatedReclamationId: complaint.id,
    );
  }

  
  
  
  
  String _messagePourStatut(String status) {
    switch (status) {
      case 'En Cours':
        return 'complaint_status_message_in_progress'.tr();
      case 'Résolue':
        return 'complaint_status_message_resolved'.tr();
      case 'Rejetée':
        return 'complaint_status_message_rejected'.tr();
      case 'Attente':
        return 'complaint_status_message_pending'.tr();
      default:
        return 'complaint_status_message_default'.tr(args: [status]);
    }
  }

  
  void stop() {
    print('ComplaintStatusWatcher: arrêt de l\'écoute');
    _subscription?.cancel();
    _subscription = null;
    _lastKnownStatus.clear();
    _demarre = false;
  }
}