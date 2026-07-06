class HttpClient {
  const HttpClient();

  Future<Response> get(Uri uri, {Map<String, String>? headers}) {
    throw UnsupportedError('HTTP client is not available on this platform.');
  }

  Future<Response> post(
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) {
    throw UnsupportedError('HTTP client is not available on this platform.');
  }
}

class Response {
  const Response(this.statusCode, this.body);

  final int statusCode;
  final String body;
}
