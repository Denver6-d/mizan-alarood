/// Downloading a pack: streamed to a file of its own, checked against the
/// size and the sha256 the catalog gives, and only then unzipped into
/// place.
library;

import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;

import 'library_files.dart';

/// A response being read.
class FetchResponse {
  FetchResponse(this.body, {this.length, this.onCancel});

  final Stream<List<int>> body;

  /// The length the server gives, if any.
  final int? length;

  /// Stops the request.
  final void Function()? onCancel;
}

/// What gets the bytes of a URL. The app's is [HttpFetcher]; the tests give
/// their own.
abstract interface class PackFetcher {
  Future<FetchResponse> open(Uri url);
}

/// Over HTTPS, following redirects (a release asset is served from
/// another host).
class HttpFetcher implements PackFetcher {
  HttpFetcher([HttpClient? client]) : _client = client ?? HttpClient();

  final HttpClient _client;

  @override
  Future<FetchResponse> open(Uri url) async {
    final request = await _client.getUrl(url);
    request.followRedirects = true;
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      unawaited(response.drain<void>().catchError((_) {}));
      throw DownloadFailure('HTTP ${response.statusCode}');
    }
    return FetchResponse(
      response,
      length: response.contentLength >= 0 ? response.contentLength : null,
      onCancel: () => request.abort(),
    );
  }
}

class DownloadFailure implements Exception {
  const DownloadFailure(this.reason);

  final String reason;

  @override
  String toString() => 'DownloadFailure: $reason';
}

class DownloadCancelled implements Exception {
  const DownloadCancelled();
}

/// One download, which can be cancelled.
class DownloadJob {
  bool _cancelled = false;
  void Function()? _stop;

  /// Stops the download; it ends with [DownloadCancelled], leaving nothing
  /// behind.
  void cancel() {
    _cancelled = true;
    _stop?.call();
  }
}

class PackDownloader {
  PackDownloader(this.files, this.fetcher);

  final LibraryFiles files;
  final PackFetcher fetcher;

  /// Downloads the pack [pack] from [url]: it must be [bytes] long and have
  /// the [sha256] given, or it is thrown away and [DownloadFailure] thrown.
  /// [progress] is told the share received, 0 to 1.
  Future<void> download({
    required String pack,
    required Uri url,
    required int bytes,
    required String sha256,
    required DownloadJob job,
    void Function(double share)? progress,
  }) async {
    files.temp.createSync(recursive: true);
    final part = File('${files.temp.path}/$pack.gz.part');
    if (part.existsSync()) part.deleteSync();
    final sink = part.openSync(mode: FileMode.write);
    final digests = _DigestSink();
    final hashing = crypto.sha256.startChunkedConversion(digests);
    var received = 0;
    var closed = false;
    void closeAll() {
      if (closed) return;
      closed = true;
      sink.closeSync();
    }

    try {
      if (job._cancelled) throw const DownloadCancelled();
      final response = await fetcher.open(url);
      if (job._cancelled) {
        response.onCancel?.call();
        throw const DownloadCancelled();
      }
      final done = Completer<void>();
      late final StreamSubscription<List<int>> subscription;
      job._stop = () {
        response.onCancel?.call();
        unawaited(subscription.cancel());
        if (!done.isCompleted) done.completeError(const DownloadCancelled());
      };
      subscription = response.body.listen(
        (chunk) {
          received += chunk.length;
          if (received > bytes) {
            unawaited(subscription.cancel());
            if (!done.isCompleted) {
              done.completeError(
                const DownloadFailure('longer than the catalog says'),
              );
            }
            return;
          }
          sink.writeFromSync(chunk);
          hashing.add(chunk);
          progress?.call(received / bytes);
        },
        onError: (Object e) {
          if (!done.isCompleted) done.completeError(DownloadFailure('$e'));
        },
        onDone: () {
          if (!done.isCompleted) done.complete();
        },
        cancelOnError: true,
      );
      await done.future;
      job._stop = null;
      closeAll();
      hashing.close();
      if (received != bytes) {
        throw DownloadFailure('$received bytes, the catalog says $bytes');
      }
      if (digests.value.toString() != sha256) {
        throw const DownloadFailure('sha256 does not match the catalog');
      }
      files.install(pack, part.readAsBytesSync(), sha256);
    } finally {
      closeAll();
      if (part.existsSync()) part.deleteSync();
    }
  }
}

class _DigestSink implements Sink<crypto.Digest> {
  late crypto.Digest value;

  @override
  void add(crypto.Digest data) => value = data;

  @override
  void close() {}
}
