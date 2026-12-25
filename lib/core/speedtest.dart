import 'dart:async';
import 'dart:io';
import 'dart:math';

class SpeedTestProgress {
  SpeedTestProgress(this.phase, this.value);
  final String phase; // ping | download | upload | done
  final double value;
}

class SpeedTestOutcome {
  SpeedTestOutcome({this.pingMs = 0, this.downloadMbps = 0, this.uploadMbps = 0, this.server = ''});
  final double pingMs;
  final double downloadMbps;
  final double uploadMbps;
  final String server;
}

/// Speed test against Cloudflare's public speed endpoints: no paid library,
/// nothing leaves the device except the test traffic itself.
class SpeedTestService {
  static const String _down = 'https://speed.cloudflare.com/__down?bytes=';
  static const String _up = 'https://speed.cloudflare.com/__up';

  Future<SpeedTestOutcome> run({void Function(SpeedTestProgress)? onProgress}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final ping = await _ping(client, onProgress);
      final down = await _download(client, onProgress);
      final up = await _upload(client, onProgress);
      onProgress?.call(SpeedTestProgress('done', 1));
      return SpeedTestOutcome(
        pingMs: ping,
        downloadMbps: down,
        uploadMbps: up,
        server: 'speed.cloudflare.com',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<double> _ping(HttpClient client, void Function(SpeedTestProgress)? onProgress) async {
    final samples = <double>[];
    for (var i = 0; i < 5; i++) {
      final sw = Stopwatch()..start();
      try {
        final req = await client.getUrl(Uri.parse('${_down}1'));
        final res = await req.close();
        await res.drain<void>();
        sw.stop();
        samples.add(sw.elapsedMilliseconds.toDouble());
      } catch (_) {
        sw.stop();
      }
      onProgress?.call(SpeedTestProgress('ping', (i + 1) / 5));
    }
    if (samples.isEmpty) return 0;
    samples.sort();
    return samples[samples.length ~/ 2];
  }

  Future<double> _download(HttpClient client, void Function(SpeedTestProgress)? onProgress) async {
    const totalBytes = 25 * 1000 * 1000;
    final sw = Stopwatch()..start();
    var received = 0;
    try {
      final req = await client.getUrl(Uri.parse('$_down$totalBytes'));
      final res = await req.close();
      await for (final chunk in res.timeout(const Duration(seconds: 20))) {
        received += chunk.length;
        final elapsed = sw.elapsedMilliseconds;
        if (elapsed > 0) {
          onProgress?.call(SpeedTestProgress('download', min(1, received / totalBytes)));
        }
        if (elapsed > 9000) break;
      }
    } catch (_) {}
    sw.stop();
    final seconds = max(sw.elapsedMilliseconds, 1) / 1000;
    return (received * 8) / seconds / 1000000;
  }

  Future<double> _upload(HttpClient client, void Function(SpeedTestProgress)? onProgress) async {
    const totalBytes = 8 * 1000 * 1000;
    final payload = List<int>.filled(64 * 1024, 7);
    final sw = Stopwatch()..start();
    var sent = 0;
    try {
      final req = await client.postUrl(Uri.parse(_up));
      req.headers.contentType = ContentType.binary;
      req.contentLength = totalBytes;
      while (sent < totalBytes) {
        final remaining = totalBytes - sent;
        final chunk = remaining >= payload.length ? payload : payload.sublist(0, remaining);
        req.add(chunk);
        sent += chunk.length;
        onProgress?.call(SpeedTestProgress('upload', min(1, sent / totalBytes)));
        if (sw.elapsedMilliseconds > 9000) break;
      }
      final res = await req.close();
      await res.drain<void>();
    } catch (_) {}
    sw.stop();
    final seconds = max(sw.elapsedMilliseconds, 1) / 1000;
    return (sent * 8) / seconds / 1000000;
  }
}
