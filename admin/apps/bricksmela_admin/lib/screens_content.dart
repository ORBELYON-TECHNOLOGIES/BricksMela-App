import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart' show AsyncView, BmFormat, CoreL10n;
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'api.dart';
import 'app.dart';
import 'l10n/gen/admin_l10n.dart';
import 'screens_ops.dart';

final _legalProvider = FutureProvider.autoDispose<List<LegalDoc>>((ref) => ref.watch(adminApiProvider).legalDocs());
final _wordsProvider = FutureProvider.autoDispose.family<List<String>, WordListKind>(
  (ref, kind) => ref.watch(adminApiProvider).wordList(kind),
);
final _reasonCodesProvider = FutureProvider.autoDispose<List<ReasonCode>>(
  (ref) => ref.watch(adminApiProvider).reasonCodes(),
);
final _ticketCategoriesProvider = FutureProvider.autoDispose<List<TicketCategoryDraft>>(
  (ref) => ref.watch(adminApiProvider).ticketCategories(),
);
final _localitiesProvider = FutureProvider.autoDispose.family<List<LocalityDraft>, String>(
  (ref, query) => ref.watch(adminApiProvider).localities(query),
);

const int _minPassword = 12;

/// Replaces the password. A temporary password from account creation must be
/// changed before anything else; any staff member may change theirs here.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  final TextEditingController _repeat = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final l = AdminL10n.of(context);
    final totp = await askTotp(context);
    if (totp == null || !mounted) return;
    setState(() => _busy = true);
    final api = ref.read(adminApiProvider);
    final ok = await runAction(context, () => api.changePassword(current: _current.text, next: _next.text, totp: totp));
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    _current.clear();
    _next.clear();
    _repeat.clear();
    final staff = ref.read(staffProvider);
    if (staff != null) {
      ref
          .read(staffSessionProvider.notifier)
          .set(
            StaffUser(
              id: staff.id,
              name: staff.name,
              email: staff.email,
              isSuperAdmin: staff.isSuperAdmin,
              permissions: staff.permissions,
              disabled: staff.disabled,
            ),
          );
    }
    BmToast.show(context, l.passwordChanged, tone: BmTone.success);
    context.go(AdminRoutes.boot);
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final forced = ref.watch(staffProvider)?.mustChangePassword ?? false;
    return Scaffold(
      appBar: forced ? null : AppBar(title: Text(l.changePasswordAction)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(BmSpace.x6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (forced) ...[
                        const Center(child: BmLogoMark(size: 72)),
                        const Gap.x6(),
                        Text(l.changePasswordTitle, textAlign: TextAlign.center, style: context.text.displayMedium),
                        const Gap.x2(),
                        Text(
                          l.changePasswordBody,
                          textAlign: TextAlign.center,
                          style: context.text.bodyLarge?.copyWith(color: context.bm.textSecondary),
                        ),
                        const Gap.x6(),
                      ],
                      BmTextField(
                        label: l.currentPassword,
                        controller: _current,
                        obscure: true,
                        visibilityLabel: l.showPassword,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v ?? '').isEmpty ? l.fieldRequired : null,
                      ),
                      const Gap.x4(),
                      BmTextField(
                        label: l.newPassword,
                        helper: l.passwordRule,
                        controller: _next,
                        obscure: true,
                        visibilityLabel: l.showPassword,
                        autofillHints: const [AutofillHints.newPassword],
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v ?? '').length < _minPassword ? l.passwordTooShort : null,
                      ),
                      const Gap.x4(),
                      BmTextField(
                        label: l.repeatPassword,
                        controller: _repeat,
                        obscure: true,
                        visibilityLabel: l.showPassword,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (v) => v != _next.text ? l.passwordMismatch : null,
                        onSubmitted: (_) => _save(),
                      ),
                      const Gap.x6(),
                      BmButton(
                        label: l.changePasswordAction,
                        variant: BmButtonVariant.secondary,
                        loading: _busy,
                        onPressed: _save,
                      ),
                      if (forced) ...[
                        const Gap.x2(),
                        BmButton(
                          label: l.signOut,
                          variant: BmButtonVariant.ghost,
                          onPressed: _busy ? null : () => ref.read(staffSessionProvider.notifier).signOut(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The content sections staff manage without an app release.
enum ContentSection { faq, legal, words, reasonCodes, ticketCategories, localities, places }

/// Section chips above the content screen.
class ContentSections extends StatelessWidget {
  const ContentSections({super.key, required this.selected, required this.onSelect});

  final ContentSection selected;
  final ValueChanged<ContentSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    String label(ContentSection s) => switch (s) {
      ContentSection.faq => l.contentFaq,
      ContentSection.legal => l.contentLegal,
      ContentSection.words => l.contentWords,
      ContentSection.reasonCodes => l.contentReasonCodes,
      ContentSection.ticketCategories => l.contentTicketCategories,
      ContentSection.localities => l.contentLocalities,
      ContentSection.places => l.contentPlaces,
    };
    return SectionChips<ContentSection>(
      values: ContentSection.values,
      selected: selected,
      label: label,
      onSelect: onSelect,
    );
  }
}

/// Legal documents (section 15): the current version of each, and publishing
/// a new, legally reviewed version.
class LegalTab extends ConsumerWidget {
  const LegalTab({super.key});

  Future<void> _publish(BuildContext context, WidgetRef ref, LegalDocType type, LegalDoc? current) async {
    final l = AdminL10n.of(context);
    final draft = await BmSheet.show<LegalDraft>(
      context,
      title: l.legalPublish,
      maxWidth: 720,
      builder: (_) => _LegalForm(type: type, current: current),
    );
    if (draft == null || !context.mounted) return;
    final totp = await askTotp(context);
    if (totp == null || !context.mounted) return;
    if (!await runAction(context, () => ref.read(adminApiProvider).publishLegal(draft, totp: totp)) ||
        !context.mounted) {
      return;
    }
    ref.invalidate(_legalProvider);
    BmToast.show(context, l.legalPublished, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final canPublish = ref.watch(staffProvider)?.can(AdminFeature.content, AdminAction.approve) ?? false;
    final value = ref.watch(_legalProvider);
    return Loaded<List<LegalDoc>>(
      value: value,
      onRetry: () => ref.invalidate(_legalProvider),
      builder: (docs) => AdminList(
        onRefresh: () => ref.refresh(_legalProvider.future),
        children: [
          BmBanner(message: l.legalReviewNote, tone: BmTone.info, icon: Icons.gavel_rounded),
          for (final type in LegalDocType.values)
            Builder(
              builder: (context) {
                final doc = docs.where((d) => d.type == type).firstOrNull;
                return BmCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.legalTypeLabel(type.name), style: context.text.titleMedium),
                      const Gap.x1(),
                      if (doc == null)
                        Text(l.legalEmpty, style: context.text.bodyMedium)
                      else ...[
                        Text(doc.title, style: context.text.bodyLarge),
                        Text(
                          l.legalVersion(doc.version, BmFormat.date(doc.publishedAt)),
                          style: context.text.labelMedium,
                        ),
                        Text(l.legalSections(doc.sections.length), style: context.text.bodySmall),
                      ],
                      if (canPublish) ...[
                        const Gap.x2(),
                        BmLink(label: l.legalPublish, onTap: () => _publish(context, ref, type, doc)),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _LegalForm extends StatefulWidget {
  const _LegalForm({required this.type, this.current});

  final LegalDocType type;
  final LegalDoc? current;

  @override
  State<_LegalForm> createState() => _LegalFormState();
}

class _LegalFormState extends State<_LegalForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(text: widget.current?.title ?? '');
  late final List<(TextEditingController, TextEditingController)> _sections = [
    for (final s in widget.current?.sections ?? const <({String heading, String body})>[])
      (TextEditingController(text: s.heading), TextEditingController(text: s.body)),
    if (widget.current == null || widget.current!.sections.isEmpty) (TextEditingController(), TextEditingController()),
  ];
  bool _material = false;

  @override
  void dispose() {
    _title.dispose();
    for (final (h, b) in _sections) {
      h.dispose();
      b.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    String? required(String? v) => (v ?? '').trim().isEmpty ? l.fieldRequired : null;
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.legalTypeLabel(widget.type.name), style: context.text.titleMedium),
          const Gap.x2(),
          BmTextField(label: l.legalTitle, controller: _title, maxLength: 120, validator: required),
          for (var i = 0; i < _sections.length; i++) ...[
            BmTextField(label: l.legalSectionHeading, controller: _sections[i].$1, maxLength: 160, validator: required),
            BmTextField(
              label: l.legalSectionBody,
              controller: _sections[i].$2,
              maxLength: 20000,
              minLines: 4,
              maxLines: 12,
              validator: required,
            ),
            if (_sections.length > 1)
              Align(
                alignment: Alignment.centerRight,
                child: BmLink(
                  label: l.legalRemoveSection,
                  onTap: () => setState(() {
                    final (h, b) = _sections.removeAt(i);
                    h.dispose();
                    b.dispose();
                  }),
                ),
              ),
            const Gap.x2(),
          ],
          BmButton(
            label: l.legalAddSection,
            icon: Icons.add_rounded,
            variant: BmButtonVariant.outline,
            onPressed: () => setState(() => _sections.add((TextEditingController(), TextEditingController()))),
          ),
          BmSwitchTile(title: l.legalMaterial, value: _material, onChanged: (v) => setState(() => _material = v)),
          const Gap.x4(),
          BmButton(
            label: l.legalPublish,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.of(context).pop(
                LegalDraft(
                  type: widget.type,
                  title: _title.text.trim(),
                  material: _material,
                  sections: [for (final (h, b) in _sections) (heading: h.text.trim(), body: b.text.trim())],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Blocked phrases (they flag listings, section 6.5) and abusive words (they
/// flag reviews and replies, section 6.6).
class WordListsTab extends ConsumerWidget {
  const WordListsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminList(
    onRefresh: () async {
      ref
        ..invalidate(_wordsProvider(WordListKind.blocked))
        ..invalidate(_wordsProvider(WordListKind.abusive));
    },
    children: [for (final kind in WordListKind.values) _WordListCard(kind: kind)],
  );
}

class _WordListCard extends ConsumerWidget {
  const _WordListCard({required this.kind});

  final WordListKind kind;

  Future<void> _edit(BuildContext context, WidgetRef ref, List<String> phrases) async {
    final l = AdminL10n.of(context);
    final controller = TextEditingController(text: phrases.join('\n'));
    final result = await BmSheet.show<List<String>>(
      context,
      owned: [controller],
      title: kind == WordListKind.blocked ? l.wordsBlocked : l.wordsAbusive,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(label: l.wordsHint, controller: controller, minLines: 8, maxLines: 16, maxLength: 20000),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () => Navigator.of(ctx).pop([
              for (final line in controller.text.split('\n'))
                if (line.trim().isNotEmpty) line.trim(),
            ]),
          ),
        ],
      ),
    );
    if (result == null || !context.mounted) return;
    final api = ref.read(adminApiProvider);
    if (!await runAction(context, () => api.saveWordList(kind, result)) || !context.mounted) return;
    ref.invalidate(_wordsProvider(kind));
    BmToast.show(context, l.wordsSaved, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final canEdit = ref.watch(staffProvider)?.can(AdminFeature.content, AdminAction.edit) ?? false;
    final value = ref.watch(_wordsProvider(kind));
    return BmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(kind == WordListKind.blocked ? l.wordsBlocked : l.wordsAbusive, style: context.text.titleMedium),
          const Gap.x2(),
          Loaded<List<String>>(
            value: value,
            onRetry: () => ref.invalidate(_wordsProvider(kind)),
            builder: (phrases) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.wordsCount(phrases.length), style: context.text.labelMedium),
                if (phrases.isNotEmpty) ...[
                  const Gap.x2(),
                  Wrap(
                    spacing: BmSpace.x2,
                    runSpacing: BmSpace.x2,
                    children: [for (final p in phrases.take(40)) BmBadge(label: p, tone: BmTone.neutral)],
                  ),
                ],
                if (canEdit) ...[const Gap.x2(), BmLink(label: l.edit, onTap: () => _edit(context, ref, phrases))],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Moderation reason codes (section 6.6: the Super Admin can edit the
/// list), grouped by the decision they explain. Codes are never deleted,
/// because decisions and the audit log refer to them; an inactive code is
/// simply no longer offered to moderators.
class ReasonCodesTab extends ConsumerWidget {
  const ReasonCodesTab({super.key});

  /// Adds a new code (existing == null) or edits one, then saves the whole
  /// list in its order.
  static Future<void> edit(BuildContext context, WidgetRef ref, ReasonCode? existing) async {
    final l = AdminL10n.of(context);
    final all = await ref.read(_reasonCodesProvider.future);
    if (!context.mounted) return;
    final result = await BmSheet.show<ReasonCode>(
      context,
      title: existing == null ? l.reasonNew : l.edit,
      builder: (_) => _ReasonForm(existing: existing, taken: {for (final c in all) c.code.toLowerCase()}),
    );
    if (result == null || !context.mounted) return;
    final next = [for (final c in all) c.code == result.code ? result : c, if (existing == null) result];
    if (!await runAction(context, () => ref.read(adminApiProvider).saveReasonCodes(next)) || !context.mounted) return;
    ref.invalidate(_reasonCodesProvider);
    BmToast.show(context, l.reasonSaved, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final canEdit = ref.watch(staffProvider)?.can(AdminFeature.content, AdminAction.edit) ?? false;
    return Loaded<List<ReasonCode>>(
      value: ref.watch(_reasonCodesProvider),
      onRetry: () => ref.invalidate(_reasonCodesProvider),
      builder: (codes) => codes.isEmpty
          ? Center(child: Text(l.reasonEmpty, style: context.text.bodyLarge))
          : AdminList(
              onRefresh: () => ref.refresh(_reasonCodesProvider.future),
              children: [
                for (final d in ModerationDecision.values.where((d) => d.needsReason))
                  if (codes.any((c) => c.decision == d))
                    BmCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l.decisionLabel(d.name), style: context.text.titleMedium),
                          for (final c in codes.where((c) => c.decision == d)) ...[
                            const Gap.x2(),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(c.label, style: context.text.bodyLarge),
                                      Text(c.code, style: context.text.labelMedium),
                                    ],
                                  ),
                                ),
                                if (!c.active) ...[
                                  BmBadge(label: l.reasonInactive, tone: BmTone.neutral),
                                  const Gap.x2(),
                                ],
                                if (canEdit) BmLink(label: l.edit, onTap: () => edit(context, ref, c)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
              ],
            ),
    );
  }
}

class _ReasonForm extends StatefulWidget {
  const _ReasonForm({required this.existing, required this.taken});

  final ReasonCode? existing;

  /// Codes in use, lower case: a new code must differ from all of them.
  final Set<String> taken;

  @override
  State<_ReasonForm> createState() => _ReasonFormState();
}

class _ReasonFormState extends State<_ReasonForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _code = TextEditingController(text: widget.existing?.code ?? '');
  late final TextEditingController _label = TextEditingController(text: widget.existing?.label ?? '');
  late ModerationDecision _decision = widget.existing?.decision ?? ModerationDecision.requestChanges;
  late bool _active = widget.existing?.active ?? true;

  @override
  void dispose() {
    _code.dispose();
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final isNew = widget.existing == null;
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isNew) ...[
            BmTextField(
              label: l.reasonCode,
              controller: _code,
              maxLength: 40,
              validator: (v) {
                final code = (v ?? '').trim();
                if (!ReasonCode.validCode(code)) return l.reasonCodeInvalid;
                if (widget.taken.contains(code.toLowerCase())) return l.reasonCodeTaken;
                return null;
              },
            ),
            Text(l.reasonCodeHint, style: context.text.labelMedium),
            const Gap.x2(),
          ] else
            Text(widget.existing!.code, style: context.text.labelLarge),
          BmTextField(
            label: l.reasonLabel,
            controller: _label,
            maxLength: 120,
            validator: (v) => (v ?? '').trim().isEmpty ? l.fieldRequired : null,
          ),
          Text(l.reasonDecision, style: context.text.labelLarge),
          const Gap.x2(),
          Wrap(
            spacing: BmSpace.x2,
            runSpacing: BmSpace.x2,
            children: [
              for (final d in ModerationDecision.values.where((d) => d.needsReason))
                BmChip(
                  label: l.decisionLabel(d.name),
                  selected: _decision == d,
                  onTap: () => setState(() => _decision = d),
                ),
            ],
          ),
          BmSwitchTile(title: l.reasonActive, value: _active, onChanged: (v) => setState(() => _active = v)),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.of(context).pop(
                ReasonCode(
                  code: isNew ? _code.text.trim() : widget.existing!.code,
                  label: _label.text.trim(),
                  decision: _decision,
                  active: _active,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Support ticket categories (section 21), as offered in the app's Contact
/// support form. Never deleted (tickets refer to them); switched off
/// instead. 'Other' always stays on: emailed tickets use it.
class TicketCategoriesTab extends ConsumerWidget {
  const TicketCategoriesTab({super.key});

  /// Adds a category (existing == null) or edits one, then saves the list.
  static Future<void> edit(BuildContext context, WidgetRef ref, TicketCategoryDraft? existing) async {
    final l = AdminL10n.of(context);
    final all = await ref.read(_ticketCategoriesProvider.future);
    if (!context.mounted) return;
    final result = await BmSheet.show<TicketCategoryDraft>(
      context,
      title: existing == null ? l.ticketCatNew : l.edit,
      builder: (_) => _TicketCategoryForm(existing: existing, taken: {for (final c in all) c.code.toLowerCase()}),
    );
    if (result == null || !context.mounted) return;
    final next = [for (final c in all) c.code == result.code ? result : c, if (existing == null) result];
    final api = ref.read(adminApiProvider);
    if (!await runAction(context, () => api.saveTicketCategories(next)) || !context.mounted) return;
    ref.invalidate(_ticketCategoriesProvider);
    BmToast.show(context, l.ticketCatSaved, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final canEdit = ref.watch(staffProvider)?.can(AdminFeature.content, AdminAction.edit) ?? false;
    return Loaded<List<TicketCategoryDraft>>(
      value: ref.watch(_ticketCategoriesProvider),
      onRetry: () => ref.invalidate(_ticketCategoriesProvider),
      builder: (categories) => categories.isEmpty
          ? Center(child: Text(l.ticketCatEmpty, style: context.text.bodyLarge))
          : AdminList(
              onRefresh: () => ref.refresh(_ticketCategoriesProvider.future),
              children: [
                BmCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, c) in categories.indexed) ...[
                        if (i > 0) const Divider(),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.label, style: context.text.bodyLarge),
                                  Text(c.code, style: context.text.labelMedium),
                                ],
                              ),
                            ),
                            if (!c.active) ...[BmBadge(label: l.reasonInactive, tone: BmTone.neutral), const Gap.x2()],
                            if (canEdit) BmLink(label: l.edit, onTap: () => edit(context, ref, c)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _TicketCategoryForm extends StatefulWidget {
  const _TicketCategoryForm({required this.existing, required this.taken});

  final TicketCategoryDraft? existing;

  /// Codes in use, lower case: a new code must differ from all of them.
  final Set<String> taken;

  @override
  State<_TicketCategoryForm> createState() => _TicketCategoryFormState();
}

class _TicketCategoryFormState extends State<_TicketCategoryForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _code = TextEditingController(text: widget.existing?.code ?? '');
  late final TextEditingController _label = TextEditingController(text: widget.existing?.label ?? '');
  late bool _active = widget.existing?.active ?? true;

  @override
  void dispose() {
    _code.dispose();
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final existing = widget.existing;
    final isOther = existing?.isOther ?? false;
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (existing == null) ...[
            BmTextField(
              label: l.ticketCatCode,
              controller: _code,
              maxLength: 40,
              validator: (v) {
                final code = (v ?? '').trim();
                if (!TicketCategoryDraft.validCode(code)) return l.ticketCatCodeInvalid;
                if (widget.taken.contains(code.toLowerCase())) return l.reasonCodeTaken;
                return null;
              },
            ),
            Text(l.ticketCatCodeHint, style: context.text.labelMedium),
            const Gap.x2(),
          ] else
            Text(existing.code, style: context.text.labelLarge),
          BmTextField(
            label: l.ticketCatLabel,
            controller: _label,
            maxLength: 60,
            validator: (v) => (v ?? '').trim().isEmpty ? l.fieldRequired : null,
          ),
          BmSwitchTile(
            title: l.ticketCatActive,
            subtitle: isOther ? l.ticketCatOtherFixed : null,
            value: isOther || _active,
            onChanged: isOther ? null : (v) => setState(() => _active = v),
          ),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.of(context).pop(
                TicketCategoryDraft(
                  code: existing?.code ?? _code.text.trim(),
                  label: _label.text.trim(),
                  active: isOther || _active,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Curated localities with PIN codes, centre point and aliases (section
/// 21.4 A). Search suggestions reload within seconds of a save.
class LocalitiesTab extends ConsumerStatefulWidget {
  const LocalitiesTab({super.key});

  @override
  ConsumerState<LocalitiesTab> createState() => _LocalitiesTabState();
}

class _LocalitiesTabState extends ConsumerState<LocalitiesTab> {
  final TextEditingController _query = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _edit(LocalityDraft? existing) async {
    final l = AdminL10n.of(context);
    final draft = await BmSheet.show<LocalityDraft>(
      context,
      title: existing == null ? l.localityNew : l.edit,
      builder: (_) => _LocalityForm(existing: existing),
    );
    if (draft == null || !mounted) return;
    if (!await runAction(context, () => ref.read(adminApiProvider).saveLocality(draft)) || !mounted) return;
    ref.invalidate(_localitiesProvider(_search));
    BmToast.show(context, l.localitySaved, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    final staff = ref.watch(staffProvider);
    final canCreate = staff?.can(AdminFeature.content, AdminAction.create) ?? false;
    final canEdit = staff?.can(AdminFeature.content, AdminAction.edit) ?? false;
    final value = ref.watch(_localitiesProvider(_search));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BmContent(
          maxWidth: BmBreakpoints.wideContentMax,
          child: Row(
            children: [
              Expanded(
                child: BmTextField(
                  label: l.localitySearch,
                  controller: _query,
                  prefixIcon: Icons.search_rounded,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (v) => setState(() => _search = v.trim()),
                ),
              ),
              if (canCreate) ...[
                const Gap.x2(),
                BmButton(
                  label: l.localityNew,
                  icon: Icons.add_rounded,
                  size: BmButtonSize.small,
                  expand: false,
                  variant: BmButtonVariant.secondary,
                  onPressed: () => _edit(null),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: Loaded<List<LocalityDraft>>(
            value: value,
            onRetry: () => ref.invalidate(_localitiesProvider(_search)),
            builder: (items) => items.isEmpty
                ? Center(child: Text(l.localityEmpty, style: context.text.bodyLarge))
                : AdminList(
                    onRefresh: () => ref.refresh(_localitiesProvider(_search).future),
                    children: [
                      for (final loc in items)
                        BmCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(loc.name, style: context.text.titleMedium),
                              Text(
                                l.localityLine(loc.city, loc.state, loc.pincodes.join(', ')),
                                style: context.text.bodyMedium,
                              ),
                              if (loc.aliases.isNotEmpty) ...[
                                const Gap.x1(),
                                Wrap(
                                  spacing: BmSpace.x2,
                                  runSpacing: BmSpace.x1,
                                  children: [
                                    for (final a in loc.aliases) BmBadge(label: a.alias, tone: BmTone.neutral),
                                  ],
                                ),
                              ],
                              if (canEdit) ...[const Gap.x1(), BmLink(label: l.edit, onTap: () => _edit(loc))],
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _LocalityForm extends StatefulWidget {
  const _LocalityForm({this.existing});

  final LocalityDraft? existing;

  @override
  State<_LocalityForm> createState() => _LocalityFormState();
}

class _LocalityFormState extends State<_LocalityForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final LocalityDraft? _e = widget.existing;
  late final TextEditingController _name = TextEditingController(text: _e?.name ?? '');
  late final TextEditingController _city = TextEditingController(text: _e?.city ?? '');
  late final TextEditingController _state = TextEditingController(text: _e?.state ?? '');
  late final TextEditingController _district = TextEditingController(text: _e?.district ?? '');
  late final TextEditingController _pins = TextEditingController(text: _e?.pincodes.join(', ') ?? '');
  late final TextEditingController _lat = TextEditingController(text: _e == null ? '' : '${_e.lat}');
  late final TextEditingController _lng = TextEditingController(text: _e == null ? '' : '${_e.lng}');
  late final TextEditingController _aliases = TextEditingController(
    text: _e?.aliases.map((a) => a.alias).join('\n') ?? '',
  );

  @override
  void dispose() {
    for (final c in [_name, _city, _state, _district, _pins, _lat, _lng, _aliases]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _pincodes => [
    for (final p in _pins.text.split(','))
      if (p.trim().isNotEmpty) p.trim(),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AdminL10n.of(context);
    String? required(String? v) => (v ?? '').trim().isEmpty ? l.fieldRequired : null;
    String? coordinate(String? v, double lo, double hi) {
      final n = double.tryParse((v ?? '').trim());
      return n == null || n < lo || n > hi ? l.coordError : null;
    }

    final number = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(12)];
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BmTextField(label: l.localityName, controller: _name, maxLength: 80, validator: required),
          BmTextField(label: l.city, controller: _city, maxLength: 80, validator: required),
          BmTextField(label: l.state, controller: _state, maxLength: 80, validator: required),
          BmTextField(label: l.district, controller: _district, maxLength: 80),
          BmTextField(
            label: l.pincodesLabel,
            controller: _pins,
            keyboardType: TextInputType.number,
            validator: (_) => _pincodes.every(Validators.pincode) ? null : l.pincodesError,
          ),
          const Gap.x2(),
          Row(
            children: [
              Expanded(
                child: BmTextField(
                  label: l.latitude,
                  controller: _lat,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: number,
                  validator: (v) => coordinate(v, 6, 37.5),
                ),
              ),
              const Gap.x2(),
              Expanded(
                child: BmTextField(
                  label: l.longitude,
                  controller: _lng,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: number,
                  validator: (v) => coordinate(v, 68, 97.5),
                ),
              ),
            ],
          ),
          const Gap.x2(),
          BmTextField(label: l.aliasesHint, controller: _aliases, minLines: 3, maxLines: 8, maxLength: 2000),
          const Gap.x4(),
          BmButton(
            label: l.save,
            variant: BmButtonVariant.secondary,
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              final kinds = {
                for (final a in _e?.aliases ?? const <({String alias, AliasKind kind})>[]) a.alias: a.kind,
              };
              Navigator.of(context).pop(
                LocalityDraft(
                  id: _e?.id,
                  name: _name.text.trim(),
                  city: _city.text.trim(),
                  state: _state.text.trim(),
                  district: _district.text.trim(),
                  pincodes: _pincodes,
                  lat: double.parse(_lat.text.trim()),
                  lng: double.parse(_lng.text.trim()),
                  aliases: [
                    for (final line in _aliases.text.split('\n'))
                      if (line.trim().isNotEmpty) (alias: line.trim(), kind: kinds[line.trim()] ?? AliasKind.short),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

final _placeRequestsProvider = FutureProvider.autoDispose<List<PlaceRequest>>(
  (ref) => ref.watch(adminApiProvider).placeRequests(),
);

/// Nearby places publishers typed that are not in the BricksMela place list
/// (LIST-10), most used first. Staff add real ones in Localities (as a
/// locality or a landmark alias), then mark them added; others are dismissed.
class PlaceRequestsTab extends ConsumerWidget {
  const PlaceRequestsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AdminL10n.of(context);
    final core = CoreL10n.of(context);
    final canEdit = ref.watch(staffProvider)?.can(AdminFeature.content, AdminAction.edit) ?? false;
    Future<void> decide(PlaceRequest p, PlaceRequestStatus status) async {
      final api = ref.read(adminApiProvider);
      if (!await runAction(context, () => api.decidePlaceRequest(p.id, status)) || !context.mounted) return;
      ref.invalidate(_placeRequestsProvider);
      BmToast.show(
        context,
        status == PlaceRequestStatus.added ? l.placeAddedToast : l.placeDismissedToast,
        tone: BmTone.success,
      );
    }

    return AsyncView<List<PlaceRequest>>(
      value: ref.watch(_placeRequestsProvider),
      onRetry: () => ref.invalidate(_placeRequestsProvider),
      builder: (items) => AdminList(
        onRefresh: () async => ref.invalidate(_placeRequestsProvider),
        children: [
          Text(l.placesHelp, style: context.text.bodyMedium),
          if (items.isEmpty) BmEmptyState(art: BmEmptyArt.search, title: l.placesEmpty, message: l.placesEmptyBody),
          for (final p in items)
            BmCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: context.text.titleMedium),
                  Text(
                    '${core.nearbyLabel(p.category)}  ·  ${[p.pincode, p.city].where((x) => x.isNotEmpty).join(', ')}',
                    style: context.text.bodySmall,
                  ),
                  Text(l.placeListings(p.listings), style: context.text.bodySmall),
                  if (canEdit) ...[
                    const Gap.x2(),
                    Wrap(
                      spacing: BmSpace.x2,
                      runSpacing: BmSpace.x2,
                      children: [
                        BmButton(
                          label: l.placeAdded,
                          icon: Icons.check_rounded,
                          variant: BmButtonVariant.secondary,
                          size: BmButtonSize.small,
                          expand: false,
                          onPressed: () => decide(p, PlaceRequestStatus.added),
                        ),
                        BmButton(
                          label: l.placeDismiss,
                          variant: BmButtonVariant.outline,
                          size: BmButtonSize.small,
                          expand: false,
                          onPressed: () => decide(p, PlaceRequestStatus.dismissed),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
