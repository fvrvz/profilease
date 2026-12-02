import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/practitioner_models.dart';

class AlertToneOption {
  final String id;
  final String label;
  final String sublabel;

  const AlertToneOption({required this.id, required this.label, required this.sublabel});
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _soundChannel = MethodChannel('com.profilease/sound');
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  List<AlertToneOption>? _cachedTones;

  static const String _channelId = 'profilease_appointments';
  static const String _channelName = 'New Appointments';
  static const String _channelDescription = 'Alerts and sound chime when a client books a slot.';
  static const String _silentChannelId = 'profilease_appointments_custom';
  static const String _silentChannelName = 'New Appointments (Custom Tone)';
  static const String bgChannelId = 'profilease_background_sync';
  static const String bgChannelName = 'Live Booking Alerts';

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
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          _silentChannelId,
          _silentChannelName,
          description: 'Visual alerts when using custom or system notification tones.',
          importance: Importance.max,
          playSound: false,
          enableVibration: true,
        ),
      );
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          bgChannelId,
          bgChannelName,
          description: 'Keeps live booking notifications active in the background.',
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
          showBadge: false,
        ),
      );
    }

    final iosImpl = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);

    final macImpl = _plugin.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>();
    await macImpl?.requestPermissions(alert: true, badge: true, sound: true);

    _initialized = true;
  }

  Future<List<AlertToneOption>> listAvailableTones({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedTones != null) {
      return _cachedTones!;
    }
    final defaults = <AlertToneOption>[
      const AlertToneOption(
        id: 'native',
        label: 'Default Phone Notification',
        sublabel: 'System default alert tone',
      ),
      const AlertToneOption(
        id: 'chime',
        label: 'ProfilEase Chime',
        sublabel: 'Built-in 3-note harmonic chime',
      ),
    ];

    try {
      final raw = await _soundChannel.invokeListMethod<dynamic>('listNotificationTones');
      if (raw != null) {
        for (final entry in raw) {
          if (entry is Map) {
            final id = (entry['id'] ?? '').toString();
            final label = (entry['label'] ?? '').toString();
            final sub = (entry['sublabel'] ?? 'Phone notification tone').toString();
            if (id.isNotEmpty && label.isNotEmpty) {
              defaults.add(AlertToneOption(id: id, label: label, sublabel: sub));
            }
          }
        }
      }
    } catch (_) {
      // Non-mobile / unsupported fallback
    }

    defaults.add(
      const AlertToneOption(
        id: 'silent',
        label: 'Silent (Banner Only)',
        sublabel: 'Visual notification without audio',
      ),
    );
    _cachedTones = defaults;
    return defaults;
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
    try {
      await init();
    } catch (_) {}

    final shouldPlay = playSound && tone != 'silent';
    if (shouldPlay) {
      try {
        await playChime(tone: tone);
      } catch (_) {}
    }

    final useBuiltInChimeChannel = shouldPlay && tone == 'chime';
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        useBuiltInChimeChannel ? _channelId : _silentChannelId,
        useBuiltInChimeChannel ? _channelName : _silentChannelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: useBuiltInChimeChannel,
        sound: useBuiltInChimeChannel ? const RawResourceAndroidNotificationSound('appointment_chime') : null,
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

    try {
      await _plugin.show(
        id: appt.id.hashCode & 0x7fffffff,
        title: 'New Appointment: ${appt.clientName}',
        body: '${appt.serviceTitle} • ${appt.appointmentDate} at ${appt.appointmentTime}',
        notificationDetails: details,
      );
    } catch (_) {}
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
