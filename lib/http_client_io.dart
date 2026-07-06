import 'dart:convert';
import 'dart:io' as io;

class HttpClient {
  HttpClient() : _client = io.HttpClient();

  final io.HttpClient _client;

  Future<Response> get(Uri uri, {Map<String, String>? headers}) async {
    final request = await _client.getUrl(uri);
    headers?.forEach(request.headers.set);
    final response = await request.close();
    final body = await utf8.decoder.bind(response).join();
    return Response(response.statusCode, body);
  }

  Future<Response> post(
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final request = await _client.postUrl(uri);
    headers?.forEach(request.headers.set);
    if (body is Map) {
      request.headers.contentType = io.ContentType.json;
      request.add(utf8.encode(jsonEncode(body)));
    } else if (body != null) {
      request.add(utf8.encode(body.toString()));
    }
    final response = await request.close();
    final responseBody = await utf8.decoder.bind(response).join();
    return Response(response.statusCode, responseBody);
  }
}

class Response {
  const Response(this.statusCode, this.body);

  final int statusCode;
  final String body;
}
