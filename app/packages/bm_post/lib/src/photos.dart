import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/gen/post_l10n.dart';
import 'post_state.dart';

/// 4. Photos: 1 to 10 in total, from the gallery or the camera, each
/// labelled by room. Every photo is compressed on the phone to WebP of at
/// most 100 KB; one that cannot fit is not uploaded and the publisher is
/// offered Choose another / Retake while the others keep uploading.
class PhotosSection extends ConsumerWidget {
  const PhotosSection({super.key, required this.listingKey});

  /// The family key of the form's [postProvider].
  final String? listingKey;

  Future<void> _add(BuildContext context, WidgetRef ref, {required bool camera}) async {
    final l = PostL10n.of(context);
    final controller = ref.read(postProvider(listingKey).notifier);
    final pipeline = ref.read(photoPipelineProvider);
    final max = ref.read(appConfigProvider).maxPhotosPerListing;
    final room = max - ref.read(postProvider(listingKey)).content.photos.length;
    if (room <= 0) return BmToast.show(context, l.photoLimit(max));

    final List<XFile> files;
    try {
      files = camera ? [?await pipeline.takePhoto()] : await pipeline.pickFromGallery();
    } on Exception {
      if (context.mounted) BmToast.show(context, l.photoUnreadable, tone: BmTone.error);
      return;
    }
    if (files.isEmpty || !context.mounted) return;
    if (files.length > room) BmToast.show(context, l.photoLimit(max));

    for (final file in files.take(room)) {
      if (!context.mounted) return;
      final label = await _pickLabel(context);
      if (label == null || !context.mounted) continue;
      try {
        final result = await controller.addPhoto(file, label);
        if (!context.mounted) return;
        final problem = switch (result) {
          PhotoReady() => null,
          PhotoTooSmall() => l.photoTooSmall,
          PhotoCannotReduce() => l.photoCannotReduce,
          PhotoUnreadable() => l.photoUnreadable,
        };
        if (problem != null) await _offerRetry(context, ref, problem);
      } on ApiException catch (e) {
        if (!context.mounted) return;
        BmToast.show(
          context,
          e.code == ApiErrorCode.network ? l.photoUploadFailed : errorMessage(context.core, e),
          tone: BmTone.error,
        );
      }
    }
  }

  Future<PhotoLabel?> _pickLabel(BuildContext context) => BmSheet.show<PhotoLabel>(
    context,
    title: PostL10n.of(context).photoLabelTitle,
    builder: (ctx) => BmChipWrap(
      children: [
        for (final label in PhotoLabel.values)
          BmChip(label: ctx.core.photoLabel(label.name), showCheck: false, onTap: () => Navigator.of(ctx).pop(label)),
      ],
    ),
  );

  /// The exact message with both buttons (MEDIA-03).
  Future<void> _offerRetry(BuildContext context, WidgetRef ref, String message) async {
    final l = PostL10n.of(context);
    final again = await BmSheet.show<bool>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmBanner(message: message, tone: BmTone.warning),
          const Gap.x4(),
          BmButton(
            label: l.photoChooseAnother,
            icon: Icons.photo_library_outlined,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          const Gap.x2(),
          BmButton(
            label: l.photoRetake,
            icon: Icons.photo_camera_outlined,
            variant: BmButtonVariant.outline,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (again != null && context.mounted) await _add(context, ref, camera: again);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = PostL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final state = ref.watch(postProvider(listingKey));
    final controller = ref.read(postProvider(listingKey).notifier);
    final photos = state.content.photos;
    final max = ref.watch(appConfigProvider).maxPhotosPerListing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.photosHint(max), style: context.text.bodySmall),
        const Gap.x3(),
        if (photos.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = (constraints.maxWidth / 168).floor().clamp(2, 5);
              final size = (constraints.maxWidth - BmSpace.x3 * (columns - 1)) / columns;
              return Wrap(
                spacing: BmSpace.x3,
                runSpacing: BmSpace.x3,
                children: [
                  for (final (index, photo) in photos.indexed)
                    SizedBox(
                      width: size,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AspectRatio(
                            aspectRatio: 1,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (state.localPhotos[photo.id] case final bytes?)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(BmRadius.photo),
                                    child: Image.memory(
                                      bytes,
                                      fit: BoxFit.cover,
                                      cacheWidth: 480,
                                      gaplessPlayback: true,
                                    ),
                                  )
                                else
                                  BmPhoto(url: photo.url, blurHash: photo.blurHash),
                                if (photo.isCover)
                                  Positioned(
                                    left: 6,
                                    top: 6,
                                    child: BmGoldBadge(label: l.photoCover, icon: Icons.star_rounded),
                                  ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: BmIconButton(
                                    icon: Icons.close_rounded,
                                    filled: true,
                                    tooltip: l.remove,
                                    onPressed: () => controller.edit((c) {
                                      final rest = [...c.photos]..remove(photo);
                                      // The cover never disappears with a deleted photo.
                                      if (photo.isCover && rest.isNotEmpty) rest[0] = rest[0].copyWith(isCover: true);
                                      return c.copyWith(photos: rest);
                                    }),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Gap.x1(),
                          Text(
                            core.photoLabel(photo.label.name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.labelLarge,
                          ),
                          // The per-photo compression tick.
                          Row(
                            children: [
                              Icon(Icons.check_circle_rounded, size: 14, color: c.success),
                              const Gap.x1(),
                              Text(l.photoCompressed((photo.bytes / 1024).ceil()), style: context.text.labelMedium),
                            ],
                          ),
                          // The publisher sets the order tenants see (MEDIA-01).
                          if (photos.length > 1)
                            Row(
                              children: [
                                BmIconButton(
                                  icon: Icons.arrow_back_rounded,
                                  tooltip: l.photoMoveEarlier,
                                  onPressed: index == 0
                                      ? null
                                      : () => controller.edit(
                                          (c) => c.copyWith(photos: PhotoOrder.move(c.photos, photo.id, -1)),
                                        ),
                                ),
                                BmIconButton(
                                  icon: Icons.arrow_forward_rounded,
                                  tooltip: l.photoMoveLater,
                                  onPressed: index == photos.length - 1
                                      ? null
                                      : () => controller.edit(
                                          (c) => c.copyWith(photos: PhotoOrder.move(c.photos, photo.id, 1)),
                                        ),
                                ),
                              ],
                            ),
                          if (!photo.isCover)
                            BmLink(
                              label: l.photoMakeCover,
                              onTap: () => controller.edit(
                                (c) => c.copyWith(
                                  photos: [for (final p in c.photos) p.copyWith(isCover: p.id == photo.id)],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        if (state.uploading > 0) ...[
          const Gap.x3(),
          Row(
            children: [
              const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              const Gap.x3(),
              Text(l.photoUploading, style: context.text.bodyMedium),
            ],
          ),
        ],
        const Gap.x4(),
        Row(
          children: [
            Expanded(
              child: BmButton(
                label: l.photoGallery,
                icon: Icons.photo_library_outlined,
                variant: BmButtonVariant.outline,
                size: BmButtonSize.medium,
                onPressed: () => _add(context, ref, camera: false),
              ),
            ),
            const Gap.x3(),
            Expanded(
              child: BmButton(
                label: l.photoCamera,
                icon: Icons.photo_camera_outlined,
                variant: BmButtonVariant.outline,
                size: BmButtonSize.medium,
                onPressed: () => _add(context, ref, camera: true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
