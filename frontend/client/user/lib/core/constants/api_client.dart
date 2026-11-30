import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef HeaderMap = Map<String, String>;

class ApiClient {
  static String? _cachedDeviceId;

  static Future<String> getDeviceId() async {
    if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
      return _cachedDeviceId!;
    }

    final prefs = await SharedPreferences.getInstance();
    String? saved = prefs.getString('app_unique_device_id');
    if (saved == null || saved.trim().isEmpty) {
      final rand = Random.secure();
      final suffix = List.generate(
        16,
        (_) => rand.nextInt(16).toRadixString(16),
      ).join();
      saved = 'dev_${DateTime.now().millisecondsSinceEpoch}_$suffix';
      await prefs.setString('app_unique_device_id', saved);
    }
    _cachedDeviceId = saved;
    return saved;
  }

  static Future<HeaderMap> _getHeaders({
    bool isJson = true,
    bool forceRefresh = false,
  }) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken(
      forceRefresh,
    );
    final deviceId = await getDeviceId();

    return {
      if (token != null) 'Authorization': 'Bearer $token',
      'X-Device-Id': deviceId,
      if (isJson) 'Content-Type': 'application/json',
      'Accept-Encoding': 'gzip',
      'ngrok-skip-browser-warning': 'true',
      'Connection': 'close', // Tránh bám vào socket cũ đã bị Ngrok reset ngầm
    };
  }

  static Future<http.Response> _executeWithNetworkRetry(
    Future<http.Response> Function(http.Client client) fn, {
    Duration timeout = const Duration(seconds: 30),
    int maxRetries = 1,
    bool retryOnTimeout = false,
  }) async {
    int attempt = 0;
    while (true) {
      final client = http.Client();
      try {
        return await fn(client).timeout(timeout);
      } on HandshakeException {
        if (attempt >= maxRetries) rethrow;
      } on SocketException {
        if (attempt >= maxRetries) rethrow;
      } on http.ClientException {
        if (attempt >= maxRetries) rethrow;
      } on TimeoutException {
        if (!retryOnTimeout || attempt >= maxRetries) rethrow;
      } finally {
        client.close();
      }

      attempt++;
      await Future.delayed(Duration(milliseconds: 300 * attempt));
    }
  }

  static Future<http.Response> _sendWithRetryOn401(
    Future<http.Response> Function(http.Client client, HeaderMap headers)
    requestFn, {
    bool isJson = true,
    Duration timeout = const Duration(seconds: 30),
    int maxRetries = 1,
    bool retryOnTimeout = false,
  }) async {
    final headers = await _getHeaders(isJson: isJson, forceRefresh: false);

    final res = await _executeWithNetworkRetry(
      (client) => requestFn(client, headers),
      timeout: timeout,
      maxRetries: maxRetries,
      retryOnTimeout: retryOnTimeout,
    );

    if (res.statusCode == 401 && FirebaseAuth.instance.currentUser != null) {
      await Future.delayed(const Duration(milliseconds: 300));

      final refreshedHeaders = await _getHeaders(
        isJson: isJson,
        forceRefresh: true,
      );

      return _executeWithNetworkRetry(
        (client) => requestFn(client, refreshedHeaders),
        timeout: timeout,
        maxRetries: 0,
        retryOnTimeout: false,
      );
    }

    return res;
  }

  static Future<http.Response> get(String url, {Duration? timeout}) {
    return _sendWithRetryOn401(
      (client, headers) => client.get(Uri.parse(url), headers: headers),
      isJson: false,
      timeout: timeout ?? const Duration(seconds: 25),
      maxRetries: 1,
      retryOnTimeout: true,
    );
  }

  static Future<http.Response> post(
    String url, {
    Map<String, dynamic>? body,
    Duration? timeout,
  }) {
    final encodedBody = body != null ? jsonEncode(body) : null;

    return _sendWithRetryOn401(
      (client, headers) =>
          client.post(Uri.parse(url), headers: headers, body: encodedBody),
      // Cho POST 45 giây và KHÔNG retry khi Timeout để tránh bắn đúp request /start
      timeout: timeout ?? const Duration(seconds: 45),
      maxRetries: 1,
      retryOnTimeout: false,
    );
  }

  static Future<http.Response> put(
    String url, {
    Map<String, dynamic>? body,
    Duration? timeout,
  }) {
    final encodedBody = body != null ? jsonEncode(body) : null;

    return _sendWithRetryOn401(
      (client, headers) =>
          client.put(Uri.parse(url), headers: headers, body: encodedBody),
      timeout: timeout ?? const Duration(seconds: 30),
      maxRetries: 1,
      retryOnTimeout: false,
    );
  }

  static Future<http.Response> delete(String url, {Duration? timeout}) {
    return _sendWithRetryOn401(
      (client, headers) => client.delete(Uri.parse(url), headers: headers),
      isJson: false,
      timeout: timeout ?? const Duration(seconds: 25),
      maxRetries: 1,
      retryOnTimeout: false,
    );
  }

  static Future<http.Response> uploadFile({
    required String url,
    required Uint8List bytes,
    required String filename,
    String fieldName = 'file',
  }) async {
    Future<http.Response> sendMultipart(bool forceRefresh) async {
      return _executeWithNetworkRetry(
        (client) async {
          final token = await FirebaseAuth.instance.currentUser?.getIdToken(
            forceRefresh,
          );
          final deviceId = await getDeviceId();

          final request = http.MultipartRequest('POST', Uri.parse(url));

          request.headers['ngrok-skip-browser-warning'] = 'true';
          request.headers['Connection'] = 'close';
          request.headers['X-Device-Id'] = deviceId;

          if (token != null) {
            request.headers['Authorization'] = 'Bearer $token';
          }

          request.files.add(
            http.MultipartFile.fromBytes(fieldName, bytes, filename: filename),
          );

          final streamedRes = await client.send(request);
          return http.Response.fromStream(streamedRes);
        },
        timeout: const Duration(seconds: 45),
        maxRetries: 1,
        retryOnTimeout: false,
      );
    }

    final res = await sendMultipart(false);

    if (res.statusCode == 401 && FirebaseAuth.instance.currentUser != null) {
      await Future.delayed(const Duration(milliseconds: 300));
      return sendMultipart(true);
    }

    return res;
  }
}