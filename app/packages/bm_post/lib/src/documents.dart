import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/post_l10n.dart';
import 'post_state.dart';

/// Documents sent for one listing's review.
final sentDocumentsProvider = FutureProvider.autoDispose.family<List<SentDocument>, String>(
  (ref, listingId) => ref.watch(apiProvider).publisher.documents(listingId),
);

/// 'Send documents' (PRIV-03): what the moderator asked for, the documents
/// already sent, and photos taken or picked now. Only moderators see them;
/// they are deleted 30 days after the decision.
class DocumentsSheet extends ConsumerStatefulWidget {
  const DocumentsSheet({super.key, required this.listing});

  final PublisherListing listing;

  static Future<void> show(BuildContext context, PublisherListing listing) => BmSheet.show<void>(
    context,
    title: PostL10n.of(context).documentsTitle,
    builder: (_) => DocumentsSheet(listing: listing),
  );

  @override
  ConsumerState<DocumentsSheet> createState() => _DocumentsSheetState();
}

class _DocumentsSheetState extends ConsumerState<DocumentsSheet> {
  bool _busy = false;

  Future<void> _add({required bool camera}) async {
    if (_busy) return;
    final l = PostL10n.of(context);
    setState(() => _busy = true);
    try {
      final PickedDocument? doc;
      try {
        doc = await ref.read(documentSourceProvider).pick(camera: camera);
      } on DocumentUnreadable {
        if (mounted) BmToast.show(context, l.documentUnreadable, tone: BmTone.warning);
        return;
      }
      if (doc == null || !mounted) return;
      if (doc.bytes.length > DocumentRules.maxBytes) {
        BmToast.show(context, l.documentTooBig, tone: BmTone.warning);
        return;
      }
      final sent = await guarded(
        context,
        () => ref.read(apiProvider).publisher.sendDocument(widget.listing.id, doc!.bytes, doc.contentType),
      );
      if (sent == null || !mounted) return;
      ref.invalidate(sentDocumentsProvider(widget.listing.id));
      BmToast.show(context, l.documentSent, tone: BmTone.success);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final sent = ref.watch(sentDocumentsProvider(widget.listing.id));
    final note = widget.listing.documentsNote;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BmBanner(title: l.documentsAsked, message: note ?? l.documentsAskedDefault, tone: BmTone.info),
        const Gap.x3(),
        AsyncView<List<SentDocument>>(
          value: sent,
          onRetry: () => ref.invalidate(sentDocumentsProvider(widget.listing.id)),
          builder: (items) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (items.isEmpty) Text(l.documentsNone, style: context.text.bodyMedium),
              for (final (i, d) in items.indexed)
                BmListRow(
                  icon: d.isPdf ? Icons.picture_as_pdf_outlined : Icons.description_outlined,
                  title: l.documentItem(i + 1),
                  subtitle: [
                    BmFormat.fileSize(d.bytes),
                    if (d.uploadedAt != null) BmFormat.dateTime(d.uploadedAt!),
                  ].join('  ·  '),
                ),
            ],
          ),
        ),
        const Gap.x3(),
        Wrap(
          spacing: BmSpace.x2,
          runSpacing: BmSpace.x2,
          children: [
            BmButton(
              label: l.documentTake,
              icon: Icons.photo_camera_outlined,
              expand: false,
              loading: _busy,
              onPressed: _busy ? null : () => _add(camera: true),
            ),
            BmButton(
              label: l.documentChoose,
              icon: Icons.photo_library_outlined,
              variant: BmButtonVariant.outline,
              expand: false,
              onPressed: _busy ? null : () => _add(camera: false),
            ),
          ],
        ),
        const Gap.x3(),
        Text(l.documentsPrivacy, style: context.text.bodySmall),
      ],
    );
  }
}
