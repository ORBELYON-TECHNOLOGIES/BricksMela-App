import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/gen/post_l10n.dart';
import 'photos.dart';
import 'post_state.dart';
import 'sections.dart';
import 'sign.dart';

/// The listing form (J5, LIST-01): 14 collapsible sections with a progress
/// bar. Only questions relevant to the property type appear, drafts autosave
/// and the Listing strength meter rises as optional details are added.
class PostScreen extends ConsumerStatefulWidget {
  const PostScreen({super.key, this.listingId});

  final String? listingId;

  @override
  ConsumerState<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends ConsumerState<PostScreen> {
  int _open = 1;
  bool _showIssues = false;
  bool _busy = false;

  String? get _key => widget.listingId;

  bool _hasContent(int section, ListingContent c) => switch (section) {
    3 => c.nearby.isNotEmpty,
    7 => c.food.availability != null,
    9 => c.displayRentPaise != null,
    13 => c.description.trim().isNotEmpty,
    _ => true,
  };

  Future<void> _continue(List<ListingIssue> issues) async {
    final l = PostL10n.of(context);
    final controller = ref.read(postProvider(_key).notifier);
    if (issues.isNotEmpty) {
      final first = issues.map((i) => i.section).reduce((a, b) => a < b ? a : b);
      setState(() {
        _showIssues = true;
        _open = first;
      });
      BmToast.show(context, l.fixSection(first, _title(l, first)), tone: BmTone.warning);
      return;
    }
    setState(() => _busy = true);
    final state = ref.read(postProvider(_key));
    final resign = state.needsReview;
    final saved = await guarded(context, controller.flush);
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved == null) return;
    if (!saved) return BmToast.show(context, l.savedOffline, tone: BmTone.warning);
    // A live listing saves at once unless the edit needs review (5.8).
    if (state.isLiveEdit && !resign) {
      BmToast.show(context, l.changesSaved, tone: BmTone.success);
      // Opened from a link or a notification there is nothing to go back to.
      if (context.canPop()) return context.pop();
      final roommate = ref.read(currentUserProvider)?.role == UserRole.tenant;
      return context.go(roommate ? BmRoutes.roommateListings : BmRoutes.myListings);
    }
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReviewScreen(listingKey: _key))));
  }

  static String _title(PostL10n l, int section) => [
    l.s1, l.s2, l.s3, l.s4, l.s5, l.s6, l.s7, l.s8, l.s9, l.s10, l.s11, l.s12, l.s13, l.s14, //
  ][section - 1];

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final state = ref.watch(postProvider(_key));
    final controller = ref.read(postProvider(_key).notifier);
    final user = ref.watch(currentUserProvider);
    final role = user?.role ?? UserRole.owner;
    final title = widget.listingId == null ? l.postTitle : l.editTitle;

    if (state.loading) {
      return BmPage(
        title: title,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (state.loadError != null) {
      return BmPage(
        title: title,
        body: BmEmptyState(
          art: BmEmptyArt.error,
          title: core.errTitle,
          message: errorMessage(core, state.loadError!),
          actionLabel: core.actionRetry,
          onAction: controller.reload,
        ),
      );
    }

    final content = state.content;
    final issues = ListingValidator.validate(
      content,
      role: role,
      now: DateTime.now(),
      maxPhotos: ref.watch(appConfigProvider).maxPhotosPerListing,
    );
    final shared = content.category?.isSharedHousing ?? false;
    bool applies(int section) => section != 7 || shared;
    bool complete(int section) =>
        applies(section) && !issues.any((i) => i.section == section) && _hasContent(section, content);
    const formSections = ListingLimits.sectionCount - 1;
    final applicable = [
      for (var s = 1; s <= formSections; s++)
        if (applies(s)) s,
    ];
    final done = applicable.where(complete).length;
    final strength = ListingStrength.compute(content);

    Widget body(int section) => switch (section) {
      1 => AddressSection(c: content, edit: controller.edit, role: role),
      2 => KeywordsSection(c: content, edit: controller.edit),
      3 => NearbySection(c: content, edit: controller.edit),
      4 => PhotosSection(listingKey: _key),
      5 => RoomsSection(c: content, edit: controller.edit),
      6 => FurnishingSection(c: content, edit: controller.edit),
      7 => FoodSection(c: content, edit: controller.edit),
      8 => RentSection(c: content, edit: controller.edit, role: role),
      9 => MoveInSection(c: content, role: role),
      10 => RulesSection(c: content, edit: controller.edit),
      11 => GateSection(c: content, edit: controller.edit),
      12 => TermsSection(c: content, edit: controller.edit),
      _ => DescriptionSection(c: content, edit: controller.edit),
    };

    return PopScope(
      // Leaving the form never loses work: pending edits are saved, also when
      // Back leaves for home because nothing is under the form.
      onPopInvokedWithResult: (_, _) {
        if (!state.isLiveEdit) unawaited(controller.flush().catchError((Object _) => false));
      },
      child: BmPage(
        title: title,
        bottomBar: BmButton(
          label: state.isLiveEdit && !state.needsReview ? l.saveChanges : l.reviewAndSign,
          loading: _busy,
          onPressed: state.uploading > 0 ? null : () => _continue(issues),
        ),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(bottom: BmSpace.x8),
          children: [
            BmContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(l.progress(done, applicable.length), style: context.text.labelLarge)),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          switch (state.save) {
                            SaveStatus.saving => l.saving,
                            SaveStatus.saved => l.saved,
                            SaveStatus.offline => l.savedOffline,
                            SaveStatus.idle => '',
                          },
                          style: context.text.labelMedium?.copyWith(
                            color: state.save == SaveStatus.offline ? c.warning : c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Gap.x2(),
                  BmProgressBar(value: done / applicable.length, semanticLabel: l.progress(done, applicable.length)),
                  const Gap.x4(),
                  Text(l.strength(strength), style: context.text.labelLarge),
                  const Gap.x2(),
                  BmProgressBar(
                    value: strength / 100,
                    gradient: BmColors.sunsetGradient,
                    semanticLabel: l.strength(strength),
                  ),
                  const Gap.x1(),
                  Text(l.strengthHint, style: context.text.bodySmall),
                  if (state.needsReview) ...[
                    const Gap.x4(),
                    BmBanner(message: l.editNeedsReview, tone: BmTone.warning),
                  ],
                  const Gap.x4(),
                  for (final section in applicable)
                    Padding(
                      padding: const EdgeInsets.only(bottom: BmSpace.x3),
                      child: BmSection(
                        index: section,
                        title: _title(l, section),
                        expanded: _open == section,
                        complete: complete(section),
                        hasError: _showIssues && issues.any((i) => i.section == section),
                        onToggle: () => setState(() => _open = _open == section ? 0 : section),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_showIssues)
                              for (final issue in issues.where((i) => i.section == section))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: BmSpace.x2),
                                  child: Text(
                                    l.issueLabel(issue.name),
                                    style: context.text.bodySmall?.copyWith(color: c.error),
                                  ),
                                ),
                            // Built only when open, so a long form stays light.
                            if (_open == section) body(section),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
