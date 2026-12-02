import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/practitioner_models.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _soundChannel = MethodChannel('com.profilease/sound');
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String _channelId = 'profilease_appointments';
  static const String _channelName = 'New Appointments';
  static const String _channelDescription = 'Alerts and sound chime when a client books a slot.';

  Future<void> init() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(settings: initSettings);

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      await androidImpl.requestNotificationsPermission();
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.max,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('appointment_chime'),
          enableVibration: true,
        ),
      );
    }

    final iosImpl = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);

    final macImpl = _plugin.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>();
    await macImpl?.requestPermissions(alert: true, badge: true, sound: true);

    _initialized = true;
  }

  Future<void> playChime({String tone = 'chime'}) async {
    if (tone == 'silent') return;
    try {
      await _soundChannel.invokeMethod<void>('playChime', {'tone': tone});
    } catch (_) {
      await SystemSound.play(SystemSoundType.alert);
    }
  }

  Future<void> notifyNewAppointment(
    AppointmentItem appt, {
    bool playSound = true,
    String tone = 'chime',
  }) async {
    await init();

    final shouldPlay = playSound && tone != 'silent';
    if (shouldPlay) {
      await playChime(tone: tone);
    }

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: shouldPlay,
        sound: shouldPlay && tone == 'chime'
            ? const RawResourceAndroidNotificationSound('appointment_chime')
            : null,
        enableVibration: true,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: shouldPlay,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: shouldPlay,
      ),
    );

    await _plugin.show(
      id: appt.id.hashCode & 0x7fffffff,
      title: 'New Appointment: ${appt.clientName}',
      body: '${appt.serviceTitle} • ${appt.appointmentDate} at ${appt.appointmentTime}',
      notificationDetails: details,
    );
  }

  Future<void> sendTestAlert({String tone = 'chime'}) async {
    await notifyNewAppointment(
      const AppointmentItem(
        id: 'test-alert',
        profileId: 'test',
        serviceId: 'test',
        serviceTitle: 'Consultation Slot',
        clientName: 'Sample Client',
        clientEmail: 'client@example.com',
        clientPhone: '+15550192',
        appointmentDate: 'Today',
        appointmentTime: '10:30 AM',
        notes: 'Test notification with selected alert tone',
        status: 'pending',
        createdAt: '',
      ),
      playSound: tone != 'silent',
      tone: tone,
    );
  }
}
