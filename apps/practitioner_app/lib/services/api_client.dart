import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/practitioner_models.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class LoginResult {
  final String token;
  final UserProfile profile;

  const LoginResult({required this.token, required this.profile});
}

class ProfileaseApiClient {
  String baseUrl;
  String? token;

  ProfileaseApiClient({
    this.baseUrl = 'https://profilease.byfaraaz.com',
    this.token,
  });

  Uri _uri(String path, [Map<String, String>? query]) {
    final cleanBase = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final uri = Uri.parse('$cleanBase$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Map<String, String> _headers({bool jsonBody = true}) {
    return {
      if (jsonBody) 'Content-Type': 'application/json',
      if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  dynamic _decodeResponse(http.Response res) {
    final text = res.body;
    dynamic decoded;
    if (text.isNotEmpty) {
      try {
        decoded = jsonDecode(text);
      } catch (_) {
        decoded = {'error': text};
      }
    }
    if (res.statusCode >= 400) {
      final msg = (decoded is Map && decoded['error'] != null)
          ? decoded['error'].toString()
          : 'Request failed (${res.statusCode})';
      throw ApiException(res.statusCode, msg);
    }
    return decoded;
  }

  Future<LoginResult> login(String email, String password) async {
    final res = await http.post(
      _uri('/api/client/login'),
      headers: _headers(),
      body: jsonEncode({'email': email.trim(), 'accessKey': password}),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    final t = (data['token'] ?? '').toString();
    final prof = UserProfile.fromJson(Map<String, dynamic>.from(data['profile'] as Map));
    token = t;
    return LoginResult(token: t, profile: prof);
  }

  Future<String> forgotPassword(String email) async {
    final res = await http.post(
      _uri('/api/client/forgot-password'),
      headers: _headers(),
      body: jsonEncode({'email': email.trim()}),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['message'] ?? 'Reset instructions sent if the account exists.').toString();
  }

  Future<UserProfile> getMe(String profileId) async {
    final res = await http.get(
      _uri('/api/client/me', {'profileId': profileId}),
      headers: _headers(jsonBody: false),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return UserProfile.fromJson(Map<String, dynamic>.from(data['profile'] as Map));
  }

  Future<List<AppointmentItem>> getAppointments(String profileId) async {
    final res = await http.get(
      _uri('/api/client/appointments', {'profileId': profileId}),
      headers: _headers(jsonBody: false),
    );
    final data = _decodeResponse(res);
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(AppointmentItem.fromJson)
          .toList();
    }
    return const [];
  }

  Future<AppointmentItem> updateAppointmentStatus(String id, String status) async {
    final res = await http.patch(
      _uri('/api/client/appointments/$id/status'),
      headers: _headers(),
      body: jsonEncode({'status': status}),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return AppointmentItem.fromJson(data);
  }

  Future<UserProfile> updateProfile(Map<String, dynamic> patch) async {
    final res = await http.put(
      _uri('/api/client/profile'),
      headers: _headers(),
      body: jsonEncode(patch),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return UserProfile.fromJson(data);
  }

  Future<String> uploadMedia(String filePath, String profileId, {String folder = 'gallery'}) async {
    final bytes = await File(filePath).readAsBytes();
    final lower = filePath.toLowerCase();
    final mimeType = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';
    final b64 = 'data:$mimeType;base64,${base64Encode(bytes)}';
    final filename = filePath.split(Platform.pathSeparator).last;

    final res = await http.post(
      _uri('/api/upload'),
      headers: _headers(),
      body: jsonEncode({
        'imageBase64': b64,
        'filename': filename,
        'mimeType': mimeType,
        'folder': folder,
      }),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['url'] ?? data['imageUrl'] ?? '').toString();
  }

  Future<void> changePassword({
    required String profileId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await http.post(
      _uri('/api/client/change-password'),
      headers: _headers(),
      body: jsonEncode({
        'profileId': profileId,
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      }),
    );
    _decodeResponse(res);
  }

  Future<String> sendWhatsAppTest(String profileId, String phone) async {
    final res = await http.post(
      _uri('/api/client/whatsapp-test'),
      headers: _headers(),
      body: jsonEncode({'profileId': profileId, 'phone': phone}),
    );
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['message'] ?? 'Test WhatsApp alert dispatched.').toString();
  }

  Future<void> contactAdmin({
    required String profileId,
    required String subject,
    required String message,
  }) async {
    final res = await http.post(
      _uri('/api/client/contact-admin'),
      headers: _headers(),
      body: jsonEncode({
        'profileId': profileId,
        'subject': subject,
        'message': message,
      }),
    );
    _decodeResponse(res);
  }
}
