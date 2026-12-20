import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/listing_l10n.dart';

/// A titled block of the details page.
class DetailSection extends StatelessWidget {
  const DetailSection({super.key, required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: BmSpace.x6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The trailing label sits beside the title when there is room and
        // drops below it on a narrow phone or at large text.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: BmSpace.x3,
          runSpacing: BmSpace.x1,
          children: [
            Semantics(header: true, child: Text(title, style: context.text.titleLarge)),
            ?trailing,
          ],
        ),
        const Gap.x3(),
        child,
      ],
    ),
  );
}

/// Price block with the total move-in cost (LIST-07). Amounts the publisher
/// did not state are listed as 'not stated', never assumed to be zero.
class MoveInCard extends StatelessWidget {
  const MoveInCard({super.key, required this.cost});

  final MoveInCost cost;

  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    final core = context.core;
    return BmCard(
      premium: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final e in cost.items.entries)
            KeyValueRow(label: core.moveInItemLabel(e.key.name), value: BmFormat.inr(e.value)),
          for (final item in cost.notStated)
            KeyValueRow(label: core.moveInItemLabel(item.name), value: core.notStated, valueColor: context.bm.warning),
          const Divider(height: BmSpace.x6),
          KeyValueRow(
            label: cost.isComplete ? l.moveInTitle : l.moveInPartial,
            value: BmFormat.inr(cost.totalPaise),
            emphasised: true,
          ),
          if (!cost.isComplete) Text(l.moveInNotStated, style: context.text.bodySmall),
        ],
      ),
    );
  }
}

/// Everything a publisher stated about a property, as a subscribed tenant
/// sees it. Also used for the pre-submission preview, so the publisher
/// reviews exactly what tenants will get (section 5.1, part 14).
class ListingContentView extends ConsumerWidget {
  const ListingContentView({super.key, required this.content, this.locationExact = false, this.distanceKm});

  final ListingContent content;
  final bool locationExact;
  final double? distanceKm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = ListingL10n.of(context);
    final core = context.core;
    final c = content;
    final catalog = ref.watch(catalogProvider).valueOrNull;
    String yesNo(bool v) => v ? l.allowed : l.notAllowed;

    final facts = <(String, String)>[
      if (c.specs.bhk != null) (l.factType, core.bhkLabel(c.specs.bhk!.name)),
      if (c.furnishing != null) (l.factFurnishing, core.furnishingLabel(c.furnishing!.name)),
      if (c.specs.areaSqft != null) (l.factArea, l.areaSqft(BmFormat.indianGroup(c.specs.areaSqft!))),
      if (c.specs.floor != null)
        (
          l.factFloor,
          c.specs.totalFloors == null ? '${c.specs.floor}' : l.floorOf(c.specs.floor!, c.specs.totalFloors!),
        ),
      if (c.specs.washrooms != null) (l.factWashrooms, '${c.specs.washrooms}'),
      if (c.specs.propertyAgeYears != null) (l.factAge, l.ageYears(c.specs.propertyAgeYears!)),
      if (c.specs.facing.isNotEmpty) (l.factFacing, c.specs.facing),
    ];
    final r = c.rent;
    final charges = <(String, String)>[
      if (!c.hasRoomOptions && r.rentPaise != null) (l.rent, BmFormat.inr(r.rentPaise!)),
      if (!c.hasRoomOptions && r.depositPaise != null) (l.deposit, BmFormat.inr(r.depositPaise!)),
      if (r.depositTerms.isNotEmpty) (l.depositTerms, r.depositTerms),
      if (r.advanceRentMonths != null) (l.advanceRent, core.monthsCount(r.advanceRentMonths!)),
      if (r.maintenanceIncluded != null)
        (
          l.maintenance,
          r.maintenanceIncluded!
              ? l.included
              : (r.maintenancePaise == null ? l.paidSeparately : l.extraAmount(BmFormat.inr(r.maintenancePaise!))),
        ),
      if (r.electricityIncluded != null)
        (
          l.electricity,
          r.electricityIncluded! ? l.included : (r.electricityNote.isEmpty ? l.paidSeparately : r.electricityNote),
        ),
      if (r.waterNote.isNotEmpty) (l.water, r.waterNote),
      if (r.hasBrokerageDisclosure)
        (l.brokerage, r.brokeragePaise != null ? BmFormat.inr(r.brokeragePaise!) : r.brokerageNote),
      if (r.negotiable != null) (l.negotiable, r.negotiable! ? core.yes : core.no),
    ];
    final ru = c.rules;
    final rules = <(String, String)>[
      if (ru.gender != null) (l.gender, core.genderLabel(ru.gender!.name)),
      if (ru.unmarriedCouples != null) (l.ruleCouples, yesNo(ru.unmarriedCouples!)),
      if (ru.visitors != null) (l.ruleVisitors, yesNo(ru.visitors!)),
      if (ru.overnightGuests != null) (l.ruleOvernight, yesNo(ru.overnightGuests!)),
      if (ru.smoking != null) (l.ruleSmoking, yesNo(ru.smoking!)),
      if (ru.alcohol != null) (l.ruleAlcohol, yesNo(ru.alcohol!)),
      if (ru.pets != null) (l.rulePets, yesNo(ru.pets!)),
      if (ru.nonVegCooking != null) (l.ruleNonVeg, yesNo(ru.nonVegCooking!)),
      if (ru.ownerOnPremises != null) (l.ruleOwner, ru.ownerOnPremises! ? core.yes : core.no),
    ];
    final t = c.terms;
    final terms = <(String, String)>[
      (l.availability, BmFormat.availability(core, t.availableFrom)),
      if (t.agreementMonths != null) (l.agreement, core.monthsCount(t.agreementMonths!)),
      if (t.lockInMonths != null) (l.lockIn, core.monthsCount(t.lockInMonths!)),
      if (t.noticeDays != null) (l.notice, core.daysCount(t.noticeDays!)),
    ];
    final a = c.address;
    final distance = distanceKm;

    Widget rows(List<(String, String)> items) => BmCard(
      elevated: false,
      padding: const EdgeInsets.symmetric(horizontal: BmSpace.x4, vertical: BmSpace.x2),
      child: Column(
        children: [for (final (k, v) in items) KeyValueRow(label: k, value: v)],
      ),
    );
    Widget chips(Iterable<String> labels) => BmChipWrap(
      children: [for (final label in labels) BmBadge(label: label, tone: BmTone.neutral)],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.roomOptions.isNotEmpty)
          DetailSection(
            title: l.roomOptions,
            child: Column(
              children: [
                for (final o in c.roomOptions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: BmSpace.x3),
                    child: _RoomOptionCard(option: o),
                  ),
              ],
            ),
          ),
        if (facts.isNotEmpty) DetailSection(title: l.keyFacts, child: rows(facts)),
        if (c.amenities.isNotEmpty)
          DetailSection(
            title: l.amenities,
            child: chips(c.amenities.map((code) => catalog?.amenityLabel(code) ?? code)),
          ),
        if (c.furnishingItems.isNotEmpty)
          DetailSection(
            title: l.furnishingItems,
            child: chips(c.furnishingItems.map((code) => catalog?.furnishingLabel(code) ?? code)),
          ),
        if (c.food.availability != null)
          DetailSection(
            title: l.food,
            child: rows([
              (
                core.foodLabel(c.food.availability!.name),
                [
                  ...c.food.meals.map((m) => core.mealLabel(m.name)),
                  if (c.food.diet != null) core.dietLabel(c.food.diet!.name),
                  if (c.food.extraCostPaise != null) l.foodExtra(BmFormat.inr(c.food.extraCostPaise!)),
                ].join(', '),
              ),
            ]),
          ),
        if (charges.isNotEmpty) DetailSection(title: l.charges, child: rows(charges)),
        if (ru.whoCanStay.isNotEmpty || rules.isNotEmpty)
          DetailSection(
            title: l.rules,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (ru.whoCanStay.isNotEmpty) ...[
                  Text(l.whoCanStay, style: context.text.labelLarge),
                  const Gap.x2(),
                  chips(ru.whoCanStay.map((p) => core.preferenceLabel(p.name))),
                  const Gap.x3(),
                ],
                if (rules.isNotEmpty) rows(rules),
                if (ru.otherRules.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: BmSpace.x2),
                    child: Text(ru.otherRules, style: context.text.bodyMedium),
                  ),
              ],
            ),
          ),
        if (c.gate.isAnswered)
          DetailSection(
            title: l.gate,
            child: rows([
              (
                l.gate,
                c.gate.access24h!
                    ? core.hours24
                    : l.gateHours(
                        BmFormat.minutesOfDay(c.gate.opensAtMinutes!),
                        BmFormat.minutesOfDay(c.gate.closesAtMinutes!),
                      ),
              ),
            ]),
          ),
        DetailSection(title: l.terms, child: rows(terms)),
        DetailSection(
          title: l.location,
          trailing: BmBadge(
            label: locationExact ? l.locationExact : l.locationApprox,
            tone: locationExact ? BmTone.success : BmTone.warning,
            icon: locationExact ? Icons.my_location_rounded : Icons.location_searching_rounded,
          ),
          child: BmCard(
            elevated: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [a.locality, a.city, a.pincode].where((s) => s.isNotEmpty).join(', '),
                  style: context.text.titleMedium,
                ),
                const Gap.x1(),
                // With 'Show full address' off the address is shared on call.
                Text(a.fullAddress.isEmpty ? l.addressOnCall : a.fullAddress, style: context.text.bodyMedium),
                if (a.landmark.isNotEmpty) Text('${l.landmark}: ${a.landmark}', style: context.text.bodyMedium),
                if (distance != null)
                  Padding(
                    padding: const EdgeInsets.only(top: BmSpace.x2),
                    // Approximate locations never show an exact distance (BR-29).
                    child: Text(
                      locationExact ? l.exactKm(distance.toStringAsFixed(1)) : l.aboutKm(distance.round()),
                      style: context.text.labelLarge,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (c.nearby.isNotEmpty)
          DetailSection(
            title: l.nearby,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                rows([
                  for (final n in c.nearby)
                    ('${n.name} (${core.nearbyLabel(n.category.name)})', core.bandLabel(n.band.name)),
                ]),
                const Gap.x2(),
                Text(l.asStated, style: context.text.bodySmall),
              ],
            ),
          ),
        if (c.description.isNotEmpty)
          DetailSection(
            title: l.about,
            child: Text(c.description, style: context.text.bodyLarge),
          ),
      ],
    );
  }
}

class _RoomOptionCard extends StatelessWidget {
  const _RoomOptionCard({required this.option});

  final RoomOption option;

  @override
  Widget build(BuildContext context) {
    final l = ListingL10n.of(context);
    final core = context.core;
    final c = context.bm;
    final o = option;
    final facilities = [
      if (o.attachedWashroom) core.flagLabel(FilterFlag.attachedWashroom.name),
      if (o.ac) core.flagLabel(FilterFlag.ac.name),
    ];
    return BmCard(
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(core.sharingLabel(o.sharing?.name ?? ''), style: context.text.titleMedium)),
              BmBadge(label: l.bedsAvailable(o.availableBeds), tone: o.hasFreeBed ? BmTone.success : BmTone.neutral),
            ],
          ),
          const Gap.x2(),
          Text(
            o.rentPaise == null ? core.rentOnRequest : l.perPerson(BmFormat.inr(o.rentPaise!)),
            style: BmType.price18.copyWith(color: c.textPrimary),
          ),
          if (o.depositPaise != null)
            Text(
              '${l.deposit}: ${BmFormat.inr(o.depositPaise!)}',
              style: context.text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
          if (facilities.isNotEmpty) ...[
            const Gap.x2(),
            BmChipWrap(
              children: [for (final f in facilities) BmBadge(label: f, tone: BmTone.neutral)],
            ),
          ],
        ],
      ),
    );
  }
}
