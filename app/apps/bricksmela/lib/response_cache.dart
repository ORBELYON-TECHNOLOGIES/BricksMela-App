import 'dart:io';

import 'package:bm_api/bm_api.dart';

/// Saved copies of safe reads, one small file each, in the app's private
/// cache folder (SRS 22.1 and 28.2: cached-first screens, offline reading).
///
/// Bounded in count and age, written atomically, and erased whenever the
/// account changes. A damaged or foreign file is treated as no copy.
class FileResponseCache implements ResponseCache {
  FileResponseCache(
    this._root, {
    this.maxEntries = 48,
    this.maxAge = const Duration(days: 7),
    DateTime Function() clock = DateTime.now,
  }) : _clock = clock;

  final Future<Directory> Function() _root;
  final int maxEntries;
  final Duration maxAge;
  final DateTime Function() _clock;

  static const String _folder = 'bm_reads';
  static const String _extension = '.json';

  late final Future<Directory> _directory = _root().then((root) => Directory('${root.path}/$_folder'));

  @override
  Future<String?> read(String key) async {
    final file = await _fileFor(key);
    if (!file.existsSync()) return null;
    if (_clock().difference(file.lastModifiedSync()) > maxAge) return null;
    final String text;
    try {
      text = await file.readAsString();
    } on FileSystemException {
      // Not valid text (a damaged file): the same as no copy.
      return null;
    }
    // The first line is the full key: two keys with the same file name can
    // never answer for each other.
    final split = text.indexOf('\n');
    if (split < 0 || text.substring(0, split) != key) return null;
    return text.substring(split + 1);
  }

  @override
  Future<void> write(String key, String body) async {
    final file = await _fileFor(key);
    await file.parent.create(recursive: true);
    // Write beside the target and rename, so a reader never sees half a file.
    final temp = File('${file.path}.tmp');
    await temp.writeAsString('$key\n$body', flush: true);
    await temp.rename(file.path);
    await _prune(file.parent, justWritten: file.uri.pathSegments.last);
  }

  @override
  Future<void> clear() async {
    final directory = await _directory;
    if (directory.existsSync()) await directory.delete(recursive: true);
  }

  Future<File> _fileFor(String key) async => File('${(await _directory).path}/${_name(key)}$_extension');

  /// Keeps the newest [maxEntries] files. The file just written is always
  /// kept: file times can be as coarse as one second, so it may tie with
  /// older files.
  Future<void> _prune(Directory directory, {required String justWritten}) async {
    bool isOlderCopy(File f) => f.path.endsWith(_extension) && f.uri.pathSegments.last != justWritten;
    final files = [
      await for (final entry in directory.list())
        if (entry is File && isOlderCopy(entry)) entry,
    ];
    final keep = maxEntries - 1;
    if (files.length <= keep) return;
    final byAge = [for (final f in files) (file: f, modified: f.lastModifiedSync())]
      ..sort((a, b) => b.modified.compareTo(a.modified));
    for (final old in byAge.skip(keep)) {
      await old.file.delete();
    }
  }

  /// A stable file name for a key (64-bit FNV-1a over its UTF-16 units, kept
  /// as two 32-bit halves so it is exact on every platform).
  static String _name(String key) {
    var low = 0x84222325;
    var high = 0xcbf29ce4;
    for (final unit in key.codeUnits) {
      low ^= unit;
      // Multiply the 64-bit value by the FNV prime 0x100000001b3.
      final lowProduct = low * 0x1b3;
      high = (high * 0x1b3 + (low << 8) + (lowProduct ~/ 0x100000000)) & 0xffffffff;
      low = lowProduct & 0xffffffff;
    }
    return '${high.toRadixString(16).padLeft(8, '0')}${low.toRadixString(16).padLeft(8, '0')}';
  }
}
