import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/catalog.dart';
import 'data/downloader.dart';
import 'data/library_files.dart';
import 'data/packs.dart';

/// The files of the library. Set when the app starts (main.dart), once the
/// folder of the app's storage is known; the tests give a folder of their
/// own.
final libraryFilesProvider = Provider<LibraryFiles>(
  (ref) => throw UnimplementedError('libraryFilesProvider is set in main'),
);

/// What downloads a pack: over HTTPS in the app.
final packFetcherProvider = Provider<PackFetcher>((ref) => HttpFetcher());

/// The catalog of every diwan.
final catalogProvider = FutureProvider<LibraryCatalog>((ref) async {
  final file = await ref.watch(libraryFilesProvider).catalog();
  return LibraryCatalog.read(file.path);
});

/// The packs on the device (downloaded, and core ones already unzipped),
/// by id. The core diwans are on the device whether or not their pack has
/// been unzipped yet: see [LibraryDiwanOnDevice].
final packsOnDeviceProvider = NotifierProvider<PacksOnDevice, Set<String>>(
  PacksOnDevice.new,
);

class PacksOnDevice extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.watch(libraryFilesProvider).packsOnDevice();

  void refresh() => state = ref.read(libraryFilesProvider).packsOnDevice();

  /// Takes the pack [pack] off the device.
  void delete(String pack) {
    ref.read(libraryFilesProvider).delete(pack);
    refresh();
  }
}

/// Whether a diwan is on the device: bundled, or downloaded.
extension LibraryDiwanOnDevice on LibraryDiwan {
  bool isOnDevice(Set<String> packs) => core || packs.contains(pack);
}

/// A download under way, or one that failed.
sealed class DownloadState {
  const DownloadState();
}

class DownloadRunning extends DownloadState {
  const DownloadRunning(this.share);

  /// How much has come, 0 to 1.
  final double share;
}

class DownloadFailed extends DownloadState {
  const DownloadFailed();
}

/// The downloads under way or failed, by pack. A pack that is not in the
/// map is not being downloaded.
final downloadsProvider =
    NotifierProvider<Downloads, Map<String, DownloadState>>(Downloads.new);

class Downloads extends Notifier<Map<String, DownloadState>> {
  final Map<String, DownloadJob> _jobs = {};

  @override
  Map<String, DownloadState> build() => const {};

  void _set(String pack, DownloadState? value) {
    final next = {...state};
    if (value == null) {
      next.remove(pack);
    } else {
      next[pack] = value;
    }
    state = next;
  }

  /// Downloads the pack [pack] from [url]; it must be [bytes] long and of
  /// the [sha256] the catalog gives.
  Future<void> start({
    required String pack,
    required String url,
    required int bytes,
    required String sha256,
  }) async {
    if (_jobs.containsKey(pack)) return;
    final job = DownloadJob();
    _jobs[pack] = job;
    _set(pack, const DownloadRunning(0));
    final downloader = PackDownloader(
      ref.read(libraryFilesProvider),
      ref.read(packFetcherProvider),
    );
    var shown = 0;
    try {
      await downloader.download(
        pack: pack,
        url: Uri.parse(url),
        bytes: bytes,
        sha256: sha256,
        job: job,
        progress: (share) {
          // A new state for each whole percent, not for every chunk.
          final percent = (share * 100).floor();
          if (percent != shown) {
            shown = percent;
            _set(pack, DownloadRunning(share));
          }
        },
      );
      ref.read(packsOnDeviceProvider.notifier).refresh();
      _set(pack, null);
    } on DownloadCancelled {
      _set(pack, null);
    } on Object {
      _set(pack, const DownloadFailed());
    } finally {
      _jobs.remove(pack);
    }
  }

  /// Stops the download of [pack]; nothing of it is kept.
  void cancel(String pack) => _jobs[pack]?.cancel();
}

/// The path of the pack [pack], ready to open: a core one is unzipped
/// from the assets the first time.
final packPathProvider = FutureProvider.family<String, String>((
  ref,
  pack,
) async {
  final catalog = await ref.watch(catalogProvider.future);
  final files = ref.watch(libraryFilesProvider);
  final diwan = catalog.byPack(pack);
  if (diwan != null && diwan.core) {
    return (await files.corePack(pack, diwan.sha256)).path;
  }
  return files.packFile(pack).path;
});

/// The poems of the diwan [pack].
final poemsProvider = FutureProvider.family<List<PoemSummary>, String>((
  ref,
  pack,
) async {
  final path = await ref.watch(packPathProvider(pack).future);
  return readPoems(path);
});

/// A poem: (the diwan's pack, the poem's id).
final poemProvider = FutureProvider.family<PoemText, (String, int)>((
  ref,
  key,
) async {
  final path = await ref.watch(packPathProvider(key.$1).future);
  return readPoem(path, key.$2);
});

/// The verses the commentary pack [pack] explains, once it is on the
/// device; empty before.
final commentedVersesProvider = Provider.family<Set<int>, String>((ref, pack) {
  final onDevice = ref.watch(packsOnDeviceProvider);
  if (!onDevice.contains(pack)) return const {};
  return readCommentedVerses(
    ref.read(libraryFilesProvider).packFile(pack).path,
  );
});

/// The commentary of a verse: (the commentary's pack, the verse's id).
final commentProvider = Provider.family<String?, (String, int)>((ref, key) {
  final onDevice = ref.watch(packsOnDeviceProvider);
  if (!onDevice.contains(key.$1)) return null;
  return readComment(
    ref.read(libraryFilesProvider).packFile(key.$1).path,
    key.$2,
  );
});

/// Runs a search over several packs: in an isolate of its own in the app,
/// so that the screen does not wait on it.
final searchRunnerProvider =
    Provider<Future<SearchResults> Function(SearchJob)>(
      (ref) =>
          (job) => Isolate.run(() => runSearch(job)),
    );
