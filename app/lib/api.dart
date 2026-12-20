// lib/api.dart
// Thin Supabase client for Forma Gym.
// Only the anon key lives here, and it is public by design: every write is
// PIN-checked server-side and every read goes through a view that exposes
// nothing private. There is no service-role key anywhere in the app.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Project coordinates. Override at build time with
///   --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON=...
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://bjiussdbqrurfqzfklez.supabase.co',
  );
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJqaXVzc2RicXJ1cmZxemZrbGV6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc2NjczNjIsImV4cCI6MjExMzI0MzM2Mn0.0gCW1MILl3Yl5vtGPm7sVKBd8sW3h07zQ0ow_UBpeO0',
  );
  static const Duration timeout = Duration(seconds: 12);
}

/// One typed error for everything the UI can hit.
/// [code] is the server's Postgres exception message, or one of:
///   network      no connection / timeout / DNS
///   http_<code>  an unexpected HTTP status with no parsable body
class ApiException implements Exception {
  final String code;
  final String message;
  final int? status;

  const ApiException(this.code, this.message, {this.status});

  bool get isNetwork => code == 'network';
  bool get isAuth => code == 'bad_pin' || code == 'pin_not_set';

  @override
  String toString() => 'ApiException($code, $status): $message';
}

class Api {
  final http.Client _client;
  final String baseUrl;
  final String anonKey;

  Api({http.Client? client, String? baseUrl, String? anonKey})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? ApiConfig.baseUrl,
        anonKey = anonKey ?? ApiConfig.anonKey;

  Map<String, String> get _headers => {
        'apikey': anonKey,
        'Authorization': 'Bearer $anonKey',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  /// POST /rest/v1/rpc/<fn>
  ///
  /// Returns the decoded JSON body: a Map for jsonb-returning functions, a
  /// scalar for the rest. Throws [ApiException] on anything that is not 2xx.
  Future<dynamic> rpc(String fn, [Map<String, dynamic> body = const {}]) async {
    final uri = Uri.parse('$baseUrl/rest/v1/rpc/$fn');
    http.Response res;
    try {
      res = await _client
          .post(uri, headers: _headers, body: jsonEncode(body))
          .timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException('network', 'انتهت مدة الاتصال');
    } on SocketException catch (e) {
      throw ApiException('network', e.message);
    } on http.ClientException catch (e) {
      throw ApiException('network', e.message);
    }
    return _decode(res);
  }

  /// GET /rest/v1/<view>?<query>
  ///
  /// Always returns a list of rows. PostgREST returns a JSON array for views.
  Future<List<Map<String, dynamic>>> view(
    String name, {
    Map<String, String> query = const {},
    String columns = '*',
  }) async {
    final uri = Uri.parse('$baseUrl/rest/v1/$name').replace(
      queryParameters: {'select': columns, ...query},
    );
    http.Response res;
    try {
      res = await _client.get(uri, headers: _headers).timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException('network', 'انتهت مدة الاتصال');
    } on SocketException catch (e) {
      throw ApiException('network', e.message);
    } on http.ClientException catch (e) {
      throw ApiException('network', e.message);
    }
    final decoded = _decode(res);
    if (decoded is List) {
      return decoded.cast<Map<String, dynamic>>();
    }
    throw ApiException('bad_shape', 'توقّعنا قائمة من $name', status: res.statusCode);
  }

  /// Single row helper for the one-row views (occupancy_now).
  Future<Map<String, dynamic>?> viewOne(
    String name, {
    Map<String, String> query = const {},
    String columns = '*',
  }) async {
    final rows = await view(name, query: query, columns: columns);
    return rows.isEmpty ? null : rows.first;
  }

  dynamic _decode(http.Response res) {
    final text = utf8.decode(res.bodyBytes);
    dynamic parsed;
    if (text.isNotEmpty) {
      try {
        parsed = jsonDecode(text);
      } catch (_) {
        parsed = null;
      }
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return parsed;
    }
    // PostgREST error envelope: {"code":"P0001","message":"bad_pin",...}
    var code = 'http_${res.statusCode}';
    var message = text.isEmpty ? 'خطأ في الاتصال بالسيرفر' : text;
    if (parsed is Map && parsed['message'] is String) {
      message = parsed['message'] as String;
      code = message;
    }
    throw ApiException(code, message, status: res.statusCode);
  }

  void close() => _client.close();
}
