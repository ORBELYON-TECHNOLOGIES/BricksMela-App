import 'dart:math' as math;

import 'package:bm_design/bm_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui.dart';

/// One piece of free software or one font in the app, with the notices its
/// licence asks the app to show.
@immutable
class PackageNotices {
  const PackageNotices(this.name, this.notices);

  final String name;
  final List<LicenseEntry> notices;
}

/// Groups licence entries by the package they belong to, sorted by name
/// without regard to case. An entry shared by several packages is listed
/// under each of them.
Future<List<PackageNotices>> groupNotices(Stream<LicenseEntry> entries) async {
  final byName = <String, List<LicenseEntry>>{};
  await for (final entry in entries) {
    for (final name in entry.packages) {
      (byName[name] ??= []).add(entry);
    }
  }
  final names = byName.keys.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return [for (final name in names) PackageNotices(name, byName[name]!)];
}

/// Everything the app is built with and must credit: the packages Flutter
/// collects at build time, plus the bundled fonts.
final licencesProvider = FutureProvider<List<PackageNotices>>((ref) {
  registerFontLicences();
  return groupNotices(LicenseRegistry.licenses);
});

/// Open-source licences: the list of free software and fonts in the app. The
/// licences of that software ask for their notices to be available to the
/// people who receive the app; this screen and [LicenceScreen] are where.
class LicencesScreen extends ConsumerWidget {
  const LicencesScreen({super.key, required this.onOpen});

  /// Opens the notices of one package.
  final void Function(BuildContext context, String package) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.core;
    return BmPage(
      title: l.licencesTitle,
      body: AsyncView<List<PackageNotices>>(
        value: ref.watch(licencesProvider),
        onRetry: () => ref.invalidate(licencesProvider),
        builder: (packages) => ListView.builder(
          padding: const EdgeInsets.only(top: BmSpace.x4, bottom: BmSpace.x8),
          itemCount: packages.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return BmContent(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.licencesIntro, style: context.text.bodyLarge),
                    const Gap.x3(),
                    Text(l.licencesDataCredit, style: context.text.bodySmall),
                    const Gap.x4(),
                  ],
                ),
              );
            }
            final package = packages[i - 1];
            return BmContent(
              child: BmListRow(
                title: package.name,
                subtitle: l.licenceCount(package.notices.length),
                onTap: () => onOpen(context, package.name),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The notices of one package, in full.
class LicenceScreen extends ConsumerWidget {
  const LicenceScreen({super.key, required this.package});

  final String package;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.core;
    return BmPage(
      title: package,
      body: AsyncView<List<PackageNotices>>(
        value: ref.watch(licencesProvider),
        onRetry: () => ref.invalidate(licencesProvider),
        builder: (packages) {
          final notices = packages.where((p) => p.name == package).firstOrNull?.notices;
          if (notices == null) {
            return BmEmptyState(art: BmEmptyArt.search, title: l.errTitle, message: l.errNotFound);
          }
          // Built one notice at a time: a package such as Flutter has
          // hundreds, and only the ones on screen are laid out.
          return ListView.separated(
            padding: const EdgeInsets.only(top: BmSpace.x4, bottom: BmSpace.x8),
            itemCount: notices.length,
            separatorBuilder: (_, _) => const BmContent(child: Divider(height: BmSpace.x8)),
            itemBuilder: (context, i) => BmContent(child: _Notice(notices[i])),
          );
        },
      ),
    );
  }
}

/// One notice, laid out as its author wrote it: indented and centred
/// paragraphs are kept.
class _Notice extends StatelessWidget {
  const _Notice(this.entry);

  final LicenseEntry entry;

  @override
  Widget build(BuildContext context) {
    final style = context.text.bodyMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final paragraph in entry.paragraphs)
          Padding(
            padding: EdgeInsetsDirectional.only(start: BmSpace.x4 * math.max(paragraph.indent, 0), bottom: BmSpace.x3),
            child: Text(
              paragraph.text,
              style: style,
              textAlign: paragraph.indent == LicenseParagraph.centeredIndent ? TextAlign.center : TextAlign.start,
            ),
          ),
      ],
    );
  }
}
