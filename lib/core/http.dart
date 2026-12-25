import 'dart:async';
import 'dart:convert';
import 'dart:io';

class HttpResult {
  HttpResult({
    required this.status,
    required this.body,
    required this.url,
    required this.headers,
  });

  final int status;
  final String body;
  final String url;
  final Map<String, String> headers;

  bool get ok => status >= 200 && status < 400;

  String? header(String name) => headers[name.toLowerCase()];
}

/// Minimal cookie store: routers rely on session cookies and this keeps the
/// flow readable without pulling a full cookie library.
class CookieJar {
  final Map<String, String> _cookies = {};

  Map<String, String> get cookies => Map.unmodifiable(_cookies);

  void absorbValue(String value) {
    final first = value.split(';').first.trim();
    if (first.isEmpty) return;
    final eq = first.indexOf('=');
    if (eq <= 0) return;
    final name = first.substring(0, eq).trim();
    final val = first.substring(eq + 1).trim();
    if (val.isEmpty || val == 'deleted') {
      _cookies.remove(name);
    } else {
      _cookies[name] = val;
    }
  }

  String? headerValue() {
    if (_cookies.isEmpty) return null;
    return _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }

  void clear() => _cookies.clear();
}

/// Thin HTTP layer over dart:io so the adapters can talk to local routers
/// (self-signed HTTPS, cookies, form posts, Basic auth).
class RouterHttp {
  RouterHttp({this.timeout = const Duration(seconds: 10)});

  final Duration timeout;
  final CookieJar jar = CookieJar();
  HttpClient? _client;
  String? basicAuth;

  HttpClient get _http => _client ??= (HttpClient()
    ..connectionTimeout = timeout
    ..userAgent = 'MyRTR/1.0'
    ..badCertificateCallback = (X509Certificate cert, String host, int port) => true);

  void setBasicAuth(String user, String pass) {
    basicAuth = 'Basic ${base64Encode(utf8.encode('$user:$pass'))}';
  }

  Future<HttpResult> get(String url, {Map<String, String>? headers}) =>
      _send('GET', url, null, headers);

  Future<HttpResult> postForm(
    String url,
    Map<String, String> fields, {
    Map<String, String>? headers,
  }) =>
      _send(
        'POST',
        url,
        Uri(queryParameters: fields).query,
        headers,
        contentType: 'application/x-www-form-urlencoded',
      );

  Future<HttpResult> postBody(
    String url,
    String body, {
    Map<String, String>? headers,
    String contentType = 'application/json',
  }) =>
      _send('POST', url, body, headers, contentType: contentType);

  Future<HttpResult> _send(
    String method,
    String url,
    String? body,
    Map<String, String>? headers, {
    String contentType = 'application/x-www-form-urlencoded',
  }) async {
    final uri = Uri.parse(url);
    final req = await _http.openUrl(method, uri).timeout(timeout);
    req.followRedirects = true;
    req.maxRedirects = 5;
    req.headers.set(HttpHeaders.acceptHeader, '*/*');
    final cookie = jar.headerValue();
    if (cookie != null) req.headers.set(HttpHeaders.cookieHeader, cookie);
    if (basicAuth != null) req.headers.set(HttpHeaders.authorizationHeader, basicAuth!);
    headers?.forEach(req.headers.set);
    if (body != null) {
      final bytes = utf8.encode(body);
      req.headers.contentType = ContentType.parse(contentType);
      req.headers.contentLength = bytes.length;
      req.add(bytes);
    }
    final res = await req.close().timeout(timeout);
    res.headers.forEach((name, values) {
      if (name.toLowerCase() == 'set-cookie') {
        for (final v in values) {
          jar.absorbValue(v);
        }
      }
    });
    final raw = await res
        .fold<List<int>>(<int>[], (prev, chunk) => prev..addAll(chunk))
        .timeout(timeout);
    final text = _decode(raw, res.headers.contentType?.charset);
    return HttpResult(
      status: res.statusCode,
      body: text,
      url: res.redirects.isEmpty ? url : res.redirects.last.location.toString(),
      headers: <String, String>{
        for (final name in _headerNames(res)) name: res.headers.value(name) ?? '',
      },
    );
  }

  Iterable<String> _headerNames(HttpClientResponse res) {
    final names = <String>{};
    res.headers.forEach((name, _) => names.add(name.toLowerCase()));
    return names;
  }

  String _decode(List<int> bytes, String? charset) {
    try {
      return utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      return latin1.decode(bytes, allowInvalid: true);
    }
  }

  void close() {
    _client?.close(force: true);
    _client = null;
    jar.clear();
    basicAuth = null;
  }
}
