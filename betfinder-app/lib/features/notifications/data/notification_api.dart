comimport 'dart:convert';

import 'package:http/http.dart' as http;

class NotificationApi {
  NotificationApi({
    required String baseUrl,
    required String Function() accessToken,
    http.Client? client,
  })  : _baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
        _accessToken = accessToken,
        _client = client ?? http.Client();

  final String _baseUrl;
  final String Function() _accessToken;
  final http.Client _client;

  Future<List<Map<String, dynamic>>> getRows(String path) async {
    final body = await _request('GET', path);
    final rows = body['data'];
    if (rows is! List) {
      throw const FormatException('Expected a list in the API data field.');
    }
    return rows.map(_asMap).toList(growable: false);
  }

  Future<Map<String, dynamic>> putRow(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final body = await _request('PUT', path, payload);
    return _asMap(body['data']);
  }

  Future<void> patch(String path) async {
    await _request('PATCH', path);
  }

  Future<void> post(String path) async {
    await _request('POST', path, const <String, dynamic>{});
  }

  void close() => _client.close();

  Future<Map<String, dynamic>> _request(
    String method,
    String path, [
    Map<String, dynamic>? payload,
  ]) async {
    if (_baseUrl.isEmpty) {
      throw StateError(
        'Missing BACKEND_URL. Configure the deployed backend URL with '
        '--dart-define=BACKEND_URL=...',
      );
    }
    final accessToken = _accessToken();
    if (accessToken.isEmpty) {
      throw StateError(
          'Your sign-in session has expired. Please sign in again.');
    }
    final uri = Uri.parse('$_baseUrl${path.startsWith('/') ? path : '/$path'}');
    final headers = <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer $accessToken',
      if (payload != null) 'Content-Type': 'application/json',
    };
    final response = switch (method) {
      'GET' => await _client.get(uri, headers: headers),
      'PUT' => await _client.put(
          uri,
          headers: headers,
          body: jsonEncode(payload),
        ),
      'PATCH' => await _client.patch(uri, headers: headers),
      'POST' => await _client.post(
          uri,
          headers: headers,
          body: jsonEncode(payload),
        ),
      _ => throw ArgumentError.value(method, 'method', 'Unsupported method.'),
    };

    if (response.statusCode < 200 || response.statusCode >= 300) {
      var message = 'Request failed with status ${response.statusCode}.';
      if (response.body.isNotEmpty) {
        try {
          final errorBody = jsonDecode(response.body);
          if (errorBody is Map) {
            final apiMessage = errorBody['message'] ?? errorBody['error'];
            if (apiMessage is String) message = apiMessage;
          }
        } on FormatException {
          message = response.body;
        }
      }
      throw NotificationApiException(response.statusCode, message);
    }

    if (response.body.isEmpty) return const {};
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const FormatException('Expected a JSON object from the API.');
    }
    return _asMap(decoded);
  }
}

class NotificationApiException implements Exception {
  const NotificationApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'Notification API error ($statusCode): $message';
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is! Map) {
    throw const FormatException('Expected an API object.');
  }
  return Map<String, dynamic>.from(value);
}
