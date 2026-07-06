// ignore_for_file: deprecated_member_use

import 'dart:html' as html;

class HttpClient {
  HttpClient();

  Future<Response> get(Uri uri, {Map<String, String>? headers}) async {
    final request = await html.HttpRequest.request(
      uri.toString(),
      method: 'GET',
      requestHeaders: headers,
    );
    return Response(request.status ?? 0, request.responseText ?? '');
  }

  Future<Response> post(
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final request = await html.HttpRequest.request(
      uri.toString(),
      method: 'POST',
      requestHeaders: headers,
      sendData: body is String ? body : body?.toString(),
    );
    return Response(request.status ?? 0, request.responseText ?? '');
  }
}

class Response {
  const Response(this.statusCode, this.body);

  final int statusCode;
  final String body;
}
