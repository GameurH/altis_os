import 'dart:convert';
import 'dart:io';

/// Minimal HTTP response value object keeping `altis_auth` pure Dart.
final class HttpResponseData {
  const HttpResponseData({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}

/// Pluggable HTTP transport for Supabase Auth/PostgREST/Edge Function calls.
abstract interface class SupabaseHttpTransport {
  Future<HttpResponseData> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  });
}

/// Default `dart:io` implementation of [SupabaseHttpTransport].
final class DartIoSupabaseHttpTransport implements SupabaseHttpTransport {
  DartIoSupabaseHttpTransport({HttpClient? httpClient})
    : _httpClient = httpClient;

  final HttpClient? _httpClient;

  @override
  Future<HttpResponseData> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? body,
  }) async {
    final ownsClient = _httpClient == null;
    final client = _httpClient ?? HttpClient();
    try {
      final request = await client.openUrl(method, uri);
      headers.forEach(request.headers.set);
      if (body != null) {
        final bytes = utf8.encode(body);
        request.headers.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close();
      final responseBody = await utf8.decoder.bind(response).join();
      return HttpResponseData(
        statusCode: response.statusCode,
        body: responseBody,
      );
    } finally {
      if (ownsClient) {
        client.close(force: true);
      }
    }
  }
}
