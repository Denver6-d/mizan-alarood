/// The files of the library on the device: the catalog, the packs of the
/// core diwans (unzipped from the app's assets the first time each is
/// opened), and the packs downloaded.
///
/// Every pack is opened read-only, and only once it is whole: a pack is
/// written under another name and renamed into place when complete.
library;

import 'dart:io';
import 'dart:typed_data';

/// Where a file of the app's assets is read from (rootBundle.load).
typedef AssetLoader = Future<ByteData> Function(String key);

class LibraryFiles {
  LibraryFiles(this.root, this.loadAsset);

  /// The folder of the library, in the app's storage.
  final Directory root;
  final AssetLoader loadAsset;

  static const String catalogAsset = 'assets/library/catalog.db';
  static String coreAsset(String pack) => 'assets/library/core/$pack.db.gz';

  Directory get packs => Directory('${root.path}/packs');
  Directory get temp => Directory('${root.path}/tmp');

  /// The pack [pack], ready to open; it may not exist.
  File packFile(String pack) => File('${packs.path}/$pack.db');

  /// What a pack was made from: the sha256 of its gzip.
  File _origin(String pack) => File('${packs.path}/$pack.sha256');

  /// How many times a core pack has been unzipped from the assets (for
  /// the tests).
  int unzipped = 0;

  bool isOnDevice(String pack) => packFile(pack).existsSync();

  /// The packs on the device, by id.
  Set<String> packsOnDevice() {
    if (!packs.existsSync()) return {};
    return {
      for (final f in packs.listSync().whereType<File>())
        if (f.path.endsWith('.db'))
          f.uri.pathSegments.last.replaceAll(RegExp(r'\.db$'), ''),
    };
  }

  /// When the pack [pack] came onto the device; null when it is not there.
  DateTime? installedAt(String pack) {
    final file = packFile(pack);
    return file.existsSync() ? file.statSync().modified : null;
  }

  /// The catalog, copied out of the assets when it is not there yet or has
  /// changed.
  Future<File> catalog() async {
    final data = await loadAsset(catalogAsset);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final file = File('${root.path}/catalog.db');
    if (!file.existsSync() || !_same(file.readAsBytesSync(), bytes)) {
      _writeWhole(file, bytes);
    }
    return file;
  }

  /// The pack of the core diwan [pack], unzipped from the assets the first
  /// time it is asked for, and again only when the catalog's [sha256] of it
  /// changes.
  Future<File> corePack(String pack, String sha256) async {
    final file = packFile(pack);
    final origin = _origin(pack);
    if (file.existsSync() &&
        origin.existsSync() &&
        origin.readAsStringSync() == sha256) {
      return file;
    }
    final data = await loadAsset(coreAsset(pack));
    final gz = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    install(pack, gz, sha256);
    unzipped++;
    return file;
  }

  /// Unzips [gz] into the pack [pack], made from a gzip of [sha256].
  void install(String pack, Uint8List gz, String sha256) {
    _writeWhole(packFile(pack), Uint8List.fromList(gzip.decode(gz)));
    _origin(pack).writeAsStringSync(sha256, flush: true);
  }

  /// Takes the pack [pack] off the device.
  void delete(String pack) {
    for (final f in [packFile(pack), _origin(pack)]) {
      if (f.existsSync()) f.deleteSync();
    }
  }

  /// The bytes the library takes on the device.
  int bytesUsed() {
    if (!root.existsSync()) return 0;
    var total = 0;
    for (final f in root.listSync(recursive: true).whereType<File>()) {
      total += f.lengthSync();
    }
    return total;
  }

  /// Writes [bytes] to [file] under another name, then renames it into
  /// place: [file] is never seen half-written.
  static void _writeWhole(File file, Uint8List bytes) {
    file.parent.createSync(recursive: true);
    final part = File('${file.path}.part');
    part.writeAsBytesSync(bytes, flush: true);
    part.renameSync(file.path);
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
