import 'package:bm_core/bm_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notices are grouped by package and sorted by name without regard to case', () async {
    const shared = LicenseEntryWithLineBreaks(['zeta', 'Alpha'], 'Shared notice');
    final packages = await groupNotices(
      Stream.fromIterable(const [
        LicenseEntryWithLineBreaks(['beta'], 'Beta notice one'),
        shared,
        LicenseEntryWithLineBreaks(['beta'], 'Beta notice two'),
      ]),
    );
    expect([for (final p in packages) p.name], ['Alpha', 'beta', 'zeta']);
    expect([for (final p in packages) p.notices.length], [1, 2, 1]);
    // An entry that covers several packages is listed under each of them.
    expect(packages.first.notices.single, same(shared));
    expect(packages.last.notices.single, same(shared));
    expect(packages[1].notices.map((n) => n.paragraphs.single.text), ['Beta notice one', 'Beta notice two']);
  });

  test('no entries give an empty list', () async {
    expect(await groupNotices(const Stream.empty()), isEmpty);
  });
}
