import 'dart:io';

import 'package:bricksmela/response_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  var now = DateTime(2026, 11, 17, 10);

  FileResponseCache cache({int maxEntries = 48}) =>
      FileResponseCache(() async => root, maxEntries: maxEntries, clock: () => now);

  setUp(() {
    root = Directory.systemTemp.createTempSync('bm_cache_test');
    now = DateTime.now();
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('a saved read comes back exactly, including Indian text and symbols', () async {
    final c = cache();
    const body = '{"name":"রয়্যাল অর্কিড","rent":"₹12,500","note":"line1\\nline2"}';
    await c.write('/search/helpers', body);
    expect(await c.read('/search/helpers'), body);
  });

  test('an unknown key, and a key that only shares a file name, are misses', () async {
    final c = cache();
    expect(await c.read('/me/favourites'), isNull);
    await c.write('/me/favourites', '{"items":[]}');
    // Overwrite the file with another key's content, as a name clash would.
    final file = Directory('${root.path}/bm_reads').listSync().whereType<File>().single;
    file.writeAsStringSync('/me/listings\n{"items":[1]}');
    expect(await c.read('/me/favourites'), isNull);
  });

  test('a damaged or empty file is a miss, never an error', () async {
    final c = cache();
    await c.write('/me/listings', '{"items":[]}');
    final file = Directory('${root.path}/bm_reads').listSync().whereType<File>().single;
    file.writeAsStringSync('');
    expect(await c.read('/me/listings'), isNull);
    file.writeAsBytesSync([0xff, 0xfe, 0x00]);
    expect(await c.read('/me/listings'), isNull);
  });

  test('writing again replaces the copy and leaves no temporary file', () async {
    final c = cache();
    await c.write('k', 'one');
    await c.write('k', 'two');
    expect(await c.read('k'), 'two');
    expect(Directory('${root.path}/bm_reads').listSync(), hasLength(1));
  });

  test('copies older than a week are not used', () async {
    final c = cache();
    await c.write('k', 'old');
    now = now.add(const Duration(days: 7, minutes: 1));
    expect(await c.read('k'), isNull);
  });

  test('only the newest entries are kept', () async {
    final c = cache(maxEntries: 5);
    for (var i = 0; i < 12; i++) {
      await c.write('/listings/search?page=$i', '$i');
    }
    expect(Directory('${root.path}/bm_reads').listSync(), hasLength(5));
    expect(await c.read('/listings/search?page=11'), '11');
  });

  test('clear removes everything, and clearing an empty cache is safe', () async {
    final c = cache();
    await c.clear();
    await c.write('a', '1');
    await c.write('b', '2');
    await c.clear();
    expect(await c.read('a'), isNull);
    expect(await c.read('b'), isNull);
    await c.write('a', '3');
    expect(await c.read('a'), '3');
  });

  test('very long keys and 500 different keys do not clash', () async {
    final c = cache(maxEntries: 600);
    final long = '/listings/search?${'f=${'x' * 400}'}';
    await c.write(long, 'long');
    for (var i = 0; i < 500; i++) {
      await c.write('key-$i', 'v$i');
    }
    expect(await c.read(long), 'long');
    for (final i in [0, 1, 249, 499]) {
      expect(await c.read('key-$i'), 'v$i');
    }
  });
}
