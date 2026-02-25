import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Stream to handle notification taps
  final StreamController<String?> _onNotificationTap =
      StreamController<String?>.broadcast();

  Stream<String?> get onNotificationTap => _onNotificationTap.stream;

  Future<void> init() async {
    // Initialize time zones
    tz.initializeTimeZones();

    // Android settings
    // Ensure you have a drawable icon named 'app_icon' or similar in res/drawable
    // For now using '@mipmap/ic_launcher' which is standard
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS settings
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestSoundPermission: false,
          requestBadgePermission: false,
          requestAlertPermission: false,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          _onNotificationTap.add(response.payload);
        }
      },
    );
  }

  Future<void> requestPermissions() async {
    // Request Android 13+ permission
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }

    // Request iOS permissions
    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    try {
      if (scheduledTime.isBefore(DateTime.now())) {
        print('Cannot schedule notification in the past');
        return;
      }

      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledTime, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'lead_reminders', // channel Id
            'Lead Reminders', // channel Name
            channelDescription: 'Notifications for lead call reminders',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            sound: 'default',
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
      print('Scheduled notification $id for $scheduledTime');
    } catch (e) {
      print('Error scheduling notification: $e');
    }
  }

  Future<void> cancelNotification(int id) async {
    await _flutterLocalNotificationsPlugin.cancel(id);
    print('Cancelled notification $id');
  }

  Future<void> cancelAll() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  // Method to show an immediate notification (for testing or immediate alerts)
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'lead_alerts',
          'Lead Alerts',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  // Method to show lead assignment notification
  Future<void> showLeadAssignmentNotification({
    required int leadId,
    int leadCount = 1,
  }) async {
    try {
      final String title = leadCount > 1
          ? 'New Leads Assigned'
          : 'New Lead Assigned';
      final String body = leadCount > 1
          ? '$leadCount leads have been assigned to you. Tap to view.'
          : 'A lead has been assigned to you. Tap to view.';

      await _flutterLocalNotificationsPlugin.show(
        leadId, // Use lead ID as notification ID
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'lead_assignments',
            'Lead Assignments',
            channelDescription: 'Notifications for new lead assignments',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            sound: 'default',
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: 'lead_$leadId',
      );
      print('Showed lead assignment notification for lead $leadId');
    } catch (e) {
      print('Error showing lead assignment notification: $e');
    }
  }

  // Method to show lead sent back notification (for admins)
  Future<void> showLeadSentBackNotification({
    required int leadId,
    int leadCount = 1,
  }) async {
    try {
      final String title = leadCount > 1 ? 'Leads Sent Back' : 'Lead Sent Back';
      final String body = leadCount > 1
          ? '$leadCount leads have been sent back by employees. Tap to view.'
          : 'A lead has been sent back by an employee. Tap to view.';

      await _flutterLocalNotificationsPlugin.show(
        leadId +
            100000, // Offset to avoid conflict with assignment notifications
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'lead_sent_back',
            'Lead Sent Back',
            channelDescription:
                'Notifications when leads are sent back to admin',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            sound: 'default',
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: 'lead_sent_back_$leadId',
      );
      print('Showed lead sent back notification for lead $leadId');
    } catch (e) {
      print('Error showing lead sent back notification: $e');
    }
  }
}
