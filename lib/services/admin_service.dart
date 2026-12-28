import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api_config.dart';

class AdminException implements Exception {
  final String code;
  const AdminException(this.code);

  @override
  String toString() => code;
}

/// Cliente da rota /api/admin. As permissões são verificadas no servidor.
class AdminService {
  static Future<Map<String, dynamic>> _call(
    String action, [
    Map<String, dynamic> params = const {},
  ]) async {
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token == null) throw const AdminException('unauthorized');

    final response = await http.post(
      Uri.parse('${apiBaseUrl()}/api/admin'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'action': action, ...params}),
    );

    Map<String, dynamic> body;
    try {
      body = Map<String, dynamic>.from(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map,
      );
    } catch (_) {
      throw AdminException('http_${response.statusCode}');
    }
    if (response.statusCode != 200) {
      throw AdminException((body['error'] ?? 'admin_failed').toString());
    }
    return body;
  }

  static Future<Map<String, dynamic>> overview() => _call('overview');

  static Future<List<Map<String, dynamic>>> users({
    String search = '',
    int page = 0,
  }) async {
    final body = await _call('users', {'search': search, 'page': page});
    return List<Map<String, dynamic>>.from(body['users'] as List);
  }

  static Future<List<Map<String, dynamic>>> audit() async {
    final body = await _call('audit');
    return List<Map<String, dynamic>>.from(body['items'] as List);
  }

  /// [action]: promote, demote, block ou unblock.
  static Future<void> changeUser(String action, String userId) =>
      _call(action, {'user_id': userId});
}
