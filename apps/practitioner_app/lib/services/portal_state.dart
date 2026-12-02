import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/practitioner_models.dart';
import '../ui/format_helpers.dart';
import 'api_client.dart';
import 'background_monitor_service.dart';
import 'notification_service.dart';

class PortalState extends ChangeNotifier {
  static const _kTokenKey = 'pf_token';
  static const _kProfileIdKey = 'pf_profile_id';
  static const _kBaseUrlKey = 'pf_base_url';
  static const _kSoundEnabledKey = 'pf_sound_enabled';
  static const _kAlertToneKey = 'pf_alert_tone';
  static const _kDarkModeKey = 'pf_dark_mode';
  static const _kTimeFormatKey = 'pf_time_format';
  static const _kDateFormatKey = 'pf_date_format';
  static const _kDisplayCurrencyKey = 'pf_display_currency';
  static const _kSeenApptIdsKey = 'pf_seen_appt_ids';
  static const _kCachedProfileKey = 'pf_cached_profile';
  static const _kCachedAppointmentsKey = 'pf_cached_appointments';

  final ProfileaseApiClient api = ProfileaseApiClient();

  UserProfile? profile;
  List<AppointmentItem> appointments = const [];
  bool initialized = false;
  bool isLoading = false;
  bool isBusy = false;
  bool soundEnabled = true;
  String alertTone = 'native';
  bool darkMode = false;
  String timeFormat = '12h';
  String dateFormat = detectDeviceDateFormat();
  String displayCurrency = detectDeviceCurrency();
  String appVersion = '1.7.2';
  AppointmentItem? latestNewAppointment;
  String? errorMessage;

  Timer? _pollTimer;
  final Set<String> _seenAppointmentIds = <String>{};

  bool get isAuthenticated => profile != null && (api.token?.isNotEmpty ?? false);
  String get baseUrl => api.baseUrl;

  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_kBaseUrlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      api.baseUrl = savedUrl;
    }
    soundEnabled = prefs.getBool(_kSoundEnabledKey) ?? true;
    alertTone = prefs.getString(_kAlertToneKey) ?? 'native';
    darkMode = prefs.getBool(_kDarkModeKey) ?? false;
    timeFormat = prefs.getString(_kTimeFormatKey) ?? '12h';
    dateFormat = prefs.getString(_kDateFormatKey) ?? detectDeviceDateFormat();
    displayCurrency = prefs.getString(_kDisplayCurrencyKey) ?? detectDeviceCurrency();

    try {
      final ver = await const MethodChannel('com.profilease/sound').invokeMethod<String>('getAppVersion');
      if (ver != null && ver.isNotEmpty) {
        appVersion = ver;
      }
    } catch (_) {
      // Keep default version on non-native test runners
    }
    final seen = prefs.getStringList(_kSeenApptIdsKey) ?? const [];
    _seenAppointmentIds.addAll(seen);

    final token = prefs.getString(_kTokenKey);
    final profileId = prefs.getString(_kProfileIdKey);

    if (token != null && token.isNotEmpty && profileId != null && profileId.isNotEmpty) {
      api.token = token;
      // Hydrate immediately from local cache for instant startup
      final cachedProf = prefs.getString(_kCachedProfileKey);
      if (cachedProf != null && cachedProf.isNotEmpty) {
        try {
          profile = UserProfile.fromJson(Map<String, dynamic>.from(jsonDecode(cachedProf) as Map));
        } catch (_) {}
      }
      final cachedAppts = prefs.getString(_kCachedAppointmentsKey);
      if (cachedAppts != null && cachedAppts.isNotEmpty) {
        try {
          final decoded = jsonDecode(cachedAppts);
          if (decoded is List) {
            appointments = decoded
                .whereType<Map>()
                .map((m) => AppointmentItem.fromJson(Map<String, dynamic>.from(m)))
                .toList();
          }
        } catch (_) {}
      }
      initialized = true;
      notifyListeners();

      // Start foreground polling & background monitor immediately
      _startPolling();
      unawaited(NotificationService.instance.init());
      unawaited(NotificationService.instance.listAvailableTones());
      unawaited(BackgroundMonitorService.start());
      unawaited(_syncSessionInBackground(profileId));
      return;
    }

    initialized = true;
    notifyListeners();
  }

  Future<void> _syncSessionInBackground(String profileId) async {
    try {
      final fresh = await api.getMe(profileId);
      profile = fresh;
      await _cacheProfile(fresh);
      await refreshAppointments(notifyNew: _seenAppointmentIds.isNotEmpty);
      _startPolling();
      notifyListeners();
    } catch (e) {
      if (e is ApiException && e.statusCode == 401) {
        await logout();
      }
    }
  }

  Future<void> _cacheProfile(UserProfile p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCachedProfileKey, jsonEncode(p.raw));
  }

  Future<void> _cacheAppointments(List<AppointmentItem> list) async {
    final prefs = await SharedPreferences.getInstance();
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
    await prefs.setString(_kCachedAppointmentsKey, jsonEncode(encoded));
  }

  Future<void> setBaseUrl(String url) async {
    final clean = url.trim();
    if (clean.isEmpty) return;
    api.baseUrl = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrlKey, clean);
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool enabled) async {
    soundEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSoundEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> setDarkMode(bool enabled) async {
    darkMode = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkModeKey, enabled);
    notifyListeners();
  }

  Future<void> setAlertTone(String tone) async {
    alertTone = tone;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAlertToneKey, tone);
    notifyListeners();
  }

  Future<void> setTimeFormat(String fmt) async {
    timeFormat = fmt;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTimeFormatKey, fmt);
    notifyListeners();
  }

  Future<void> setDateFormat(String fmt) async {
    dateFormat = fmt;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDateFormatKey, fmt);
    notifyListeners();
  }

  Future<void> setDisplayCurrency(String code) async {
    displayCurrency = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDisplayCurrencyKey, code);
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = await api.login(email, password);
      profile = result.profile;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTokenKey, result.token);
      await prefs.setString(_kProfileIdKey, result.profile.id);
      await prefs.setString(_kBaseUrlKey, api.baseUrl);
      await _cacheProfile(result.profile);

      await refreshAppointments(notifyNew: false);
      await NotificationService.instance.init();
      unawaited(NotificationService.instance.listAvailableTones());
      unawaited(BackgroundMonitorService.start());
      _startPolling();
    } catch (e) {
      errorMessage = e.toString();
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    unawaited(BackgroundMonitorService.stop());
    api.token = null;
    profile = null;
    appointments = const [];
    latestNewAppointment = null;
    _seenAppointmentIds.clear();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kProfileIdKey);
    await prefs.remove(_kSeenApptIdsKey);
    await prefs.remove(_kCachedProfileKey);
    await prefs.remove(_kCachedAppointmentsKey);
    notifyListeners();
  }

  void dismissBanner() {
    latestNewAppointment = null;
    notifyListeners();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      refreshAppointments(notifyNew: true);
    });
  }

  Future<void> refreshAppointments({bool notifyNew = true}) async {
    final p = profile;
    if (p == null) return;
    try {
      final list = await api.getAppointments(p.id);
      List<AppointmentItem> incoming = const [];

      if (_seenAppointmentIds.isEmpty && !notifyNew) {
        _seenAppointmentIds.addAll(list.map((a) => a.id));
        await _persistSeenIds();
      } else if (notifyNew) {
        final prefs = await SharedPreferences.getInstance();
        final persistedSeen = prefs.getStringList(_kSeenApptIdsKey);
        if (persistedSeen != null) {
          _seenAppointmentIds.addAll(persistedSeen);
        }
        incoming = list.where((a) => !_seenAppointmentIds.contains(a.id)).toList();
        if (incoming.isNotEmpty) {
          for (final appt in incoming) {
            _seenAppointmentIds.add(appt.id);
            latestNewAppointment = appt;
          }
          await _persistSeenIds();
        }
      }

      // Always update appointments & UI state first before firing notifications
      appointments = list;
      await _cacheAppointments(list);
      notifyListeners();

      for (final appt in incoming) {
        await NotificationService.instance.notifyNewAppointment(
          appt,
          playSound: soundEnabled,
          tone: alertTone,
        );
      }
    } catch (e) {
      debugPrint('Appointment poll error: $e');
    }
  }

  Future<void> _persistSeenIds() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kSeenApptIdsKey, _seenAppointmentIds.take(200).toList());
  }

  Future<void> updateAppointmentStatus(String id, String status) async {
    isBusy = true;
    notifyListeners();
    try {
      final updated = await api.updateAppointmentStatus(id, status);
      appointments = appointments.map((a) => a.id == id ? updated : a).toList();
      if (latestNewAppointment?.id == id) {
        latestNewAppointment = null;
      }
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile(Map<String, dynamic> fields) async {
    final p = profile;
    if (p == null) return;
    isBusy = true;
    notifyListeners();
    try {
      final payload = <String, dynamic>{
        'id': p.id,
        ...fields,
      };
      profile = await api.updateProfile(payload);
      await _cacheProfile(profile!);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> reloadProfile() async {
    final p = profile;
    if (p == null) return;
    profile = await api.getMe(p.id);
    notifyListeners();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
