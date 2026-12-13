import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/app_config.dart';
import '../error/exceptions.dart';
import 'access_token_provider.dart';

/// Cliente HTTP de la capa de datos hacia la API REST v1 del backend.
///
/// Adjunta el access token de Supabase (sesión normal o anónima). Lanza
/// [ServerException] o [NetworkException]; los repositorios las convierten en
/// `Failure` para que nunca lleguen al dominio.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  AccessTokenProvider? _tokens;

  /// Fuente del JWT vigente (Supabase Auth).
  set tokenProvider(AccessTokenProvider provider) => _tokens = provider;

  static const _timeout = Duration(seconds: 45);

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${AppConfig.apiUrl}$path').replace(queryParameters: query);

  Future<Map<String, String>> _headers({
    bool json = true,
    bool auth = true,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (json) headers['Content-Type'] = 'application/json';
    final token = auth ? await _tokens?.accessToken() : null;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    bool auth = true,
  }) => _send(
    () async => _client.get(
      _uri(path, query),
      headers: await _headers(json: false, auth: auth),
    ),
  );

  Future<Map<String, dynamic>> post(
    String path,
    Object? body, {
    bool auth = true,
  }) => _send(
    () async => _client.post(
      _uri(path),
      headers: await _headers(auth: auth),
      body: jsonEncode(body),
    ),
  );

  Future<Map<String, dynamic>> patch(String path, Object? body) => _send(
    () async => _client.patch(
      _uri(path),
      headers: await _headers(),
      body: jsonEncode(body),
    ),
  );

  Future<Map<String, dynamic>> delete(String path, {bool auth = true}) =>
      _send(
        () async => _client.delete(
          _uri(path),
          headers: await _headers(json: false, auth: auth),
        ),
      );

  Future<Map<String, dynamic>> uploadImage(
    String path, {
    required String field,
    required List<int> bytes,
    required String filename,
    required String mimeType,
  }) {
    return _send(() async {
      final request = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll(await _headers(json: false))
        ..files.add(
          http.MultipartFile.fromBytes(
            field,
            bytes,
            filename: filename,
            contentType: MediaType.parse(mimeType),
          ),
        );
      return http.Response.fromStream(await _client.send(request));
    });
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() call,
  ) async {
    final http.Response response;
    try {
      response = await call().timeout(_timeout);
    } on TimeoutException {
      throw const NetworkException(
        'El servidor tardó demasiado en responder. Intenta de nuevo.',
      );
    } catch (_) {
      throw const NetworkException(
        'No hay conexión con el servidor. Revisa tu internet e intenta de nuevo.',
      );
    }

    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      data = decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } catch (_) {
      throw ServerException(
        'El servidor no devolvió una respuesta válida (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 400) {
      throw ServerException(
        (data['error'] as String?) ??
            'Ocurrió un error inesperado (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return data;
  }
}
