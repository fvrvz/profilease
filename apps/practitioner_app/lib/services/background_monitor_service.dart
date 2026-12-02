import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'notification_service.dart';

@pragma('vm:entry-point')
Future<void> _onBackgroundStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  service.on('stop').listen((_) {
    service.stopSelf();
  });

  try {
    await NotificationService.instance.init();
  } catch (_) {}

  Timer.periodic(const Duration(seconds: 20), (timer) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();

      final token = prefs.getString('pf_token');
      final profileId = prefs.getString('pf_profile_id');
      if (token == null || token.isEmpty || profileId == null || profileId.isEmpty) {
        return;
      }

      final baseUrl = prefs.getString('pf_base_url') ?? 'https://profilease.byfaraaz.com';
      final soundEnabled = prefs.getBool('pf_sound_enabled') ?? true;
      final alertTone = prefs.getString('pf_alert_tone') ?? 'native';
      final seen = (prefs.getStringList('pf_seen_appt_ids') ?? const []).toSet();

      final api = ProfileaseApiClient(baseUrl: baseUrl, token: token);
      final list = await api.getAppointments(profileId);

      if (seen.isEmpty && list.isNotEmpty) {
        await prefs.setStringList('pf_seen_appt_ids', list.map((a) => a.id).take(200).toList());
        return;
      }

      final incoming = list.where((a) => !seen.contains(a.id)).toList();
      if (incoming.isNotEmpty) {
        for (final appt in incoming) {
          seen.add(appt.id);
          await NotificationService.instance.notifyNewAppointment(
            appt,
            playSound: soundEnabled,
            tone: alertTone,
          );
        }
        await prefs.setStringList('pf_seen_appt_ids', seen.take(200).toList());
        final encoded = list
            .map((a) => {
                  'id': a.id,
                  'profileId': a.profileId,
                  'serviceId': a.serviceId,
                  'serviceTitle': a.serviceTitle,
                  'clientName': a.clientName,
                  'clientEmail': a.clientEmail,
                  'clientPhone': a.clientPhone,
                  'appointmentDate': a.appointmentDate,
                  'appointmentTime': a.appointmentTime,
                  'notes': a.notes,
                  'status': a.status,
                  'actionToken': a.actionToken,
                  'createdAt': a.createdAt,
                })
            .toList();
        await prefs.setString('pf_cached_appointments', jsonEncode(encoded));
        service.invoke('new_appointments');
      }
    } catch (_) {
      // Keep polling silently on transient network failures
    }
  });
}

class BackgroundMonitorService {
  static bool _configured = false;
  static const _channel = MethodChannel('com.profilease/sound');

  static bool get _isMobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static Future<void> init() async {
    if (_configured || !_isMobile) return;
    try {
      final service = FlutterBackgroundService();
      await service.configure(
        androidConfiguration: AndroidConfiguration(
          onStart: _onBackgroundStart,
          autoStart: false,
          autoStartOnBoot: true,
          isForegroundMode: true,
          notificationChannelId: NotificationService.bgChannelId,
          initialNotificationTitle: 'ProfilEase Desk',
          initialNotificationContent: 'Listening for new client bookings',
          foregroundServiceNotificationId: 8842,
          foregroundServiceTypes: [AndroidForegroundType.dataSync],
        ),
        iosConfiguration: IosConfiguration(
          autoStart: false,
          onForeground: _onBackgroundStart,
        ),
      );
      _configured = true;
    } catch (e) {
      debugPrint('Background service configure error: $e');
    }
  }

  static Future<void> start() async {
    if (!_isMobile) return;
    try {
      await init();
      final service = FlutterBackgroundService();
      final running = await service.isRunning();
      if (!running) {
        await service.startService();
      }
    } catch (e) {
      debugPrint('Background service start error: $e');
    }
  }

  static Future<void> stop() async {
    if (!_isMobile) return;
    try {
      final service = FlutterBackgroundService();
      if (await service.isRunning()) {
        service.invoke('stop');
      }
    } catch (_) {}
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      final result = await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestIgnoreBatteryOptimizations() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }
}
