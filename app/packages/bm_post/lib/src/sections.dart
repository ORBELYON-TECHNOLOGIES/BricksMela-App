import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:bm_design/bm_design.dart';
import 'package:bm_listing/bm_listing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/post_l10n.dart';
import 'fields.dart';

typedef Edit = void Function(ListingContent Function(ListingContent c) change);

/// 1. Identity and address. PIN code fills city, district and state from
/// BricksMela's own location database (no maps, BR-26).
class AddressSection extends ConsumerStatefulWidget {
  const AddressSection({super.key, required this.c, required this.edit, required this.role});

  final ListingContent c;
  final Edit edit;
  final UserRole role;

  @override
  ConsumerState<AddressSection> createState() => _AddressSectionState();
}

class _AddressSectionState extends ConsumerState<AddressSection> {
  PincodeInfo? _info;
  bool _unknown = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    if (Validators.pincode(widget.c.address.pincode)) _lookup(widget.c.address.pincode, apply: false);
  }

  Future<void> _lookup(String pin, {bool apply = true}) async {
    try {
      final info = await ref.read(apiProvider).account.pincode(pin);
      if (!mounted || widget.c.address.pincode != pin) return;
      setState(() {
        _info = info;
        _unknown = info == null;
      });
      if (info != null && apply) {
        widget.edit(
          (c) => c.copyWith(
            address: c.address.copyWith(city: info.city, district: info.district, state: info.state),
          ),
        );
      }
    } on ApiException {
      // The PIN code is validated again by the server on save.
    }
  }

  void _address(ListingAddress Function(ListingAddress a) change) =>
      widget.edit((c) => c.copyWith(address: change(c.address)));

  Future<void> _useGps() async {
    final l = PostL10n.of(context);
    setState(() => _locating = true);
    final result = await ref.read(deviceLocationProvider).current(precise: true);
    if (!mounted) return;
    setState(() => _locating = false);
    final point = result.point;
    if (point == null) return BmToast.show(context, l.gpsFailed);
    _address((a) => a.copyWith(hasExactGps: true, gps: Opt(point)));
    BmToast.show(context, l.gpsAdded, tone: BmTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final core = context.core;
    final c = widget.c;
    final a = c.address;
    final tenant = widget.role == UserRole.tenant;
    final info = _info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        if (tenant)
          BmBanner(message: l.tenantRoommateOnly)
        else
          ChipField<PropertyCategory>(
            label: l.propertyType,
            options: PropertyCategory.values,
            labelOf: (v) => core.categoryLabel(v.name),
            single: c.category,
            clearable: false,
            onSingle: (v) => widget.edit((c) => c.copyWith(category: Opt(v))),
          ),
        DraftText(
          label: l.propertyName,
          value: c.name,
          optional: false,
          maxLength: ListingLimits.nameMax,
          capitalization: TextCapitalization.words,
          onChanged: (v) => widget.edit((c) => c.copyWith(name: v)),
        ),
        BmTextField(
          label: l.pincode,
          initialValue: a.pincode,
          keyboardType: TextInputType.number,
          errorText: _unknown ? l.pincodeUnknown : null,
          helper: a.city.isEmpty ? null : l.cityStateAuto(a.city, a.district, a.state),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          onChanged: (v) {
            setState(() {
              _info = null;
              _unknown = false;
            });
            _address((a) => a.copyWith(pincode: v, city: '', district: '', state: ''));
            if (Validators.pincode(v)) _lookup(v);
          },
        ),
        if (info != null && info.localities.isNotEmpty)
          ChipField<String>(
            label: l.locality,
            options: info.localities,
            labelOf: (v) => v,
            single: info.localities.contains(a.locality) ? a.locality : null,
            onSingle: (v) => _address((a) => a.copyWith(locality: v ?? '')),
          )
        else
          DraftText(
            label: l.locality,
            value: a.locality,
            optional: false,
            capitalization: TextCapitalization.words,
            onChanged: (v) => _address((a) => a.copyWith(locality: v)),
          ),
        DraftText(
          label: l.fullAddress,
          value: a.fullAddress,
          optional: false,
          maxLines: 3,
          onChanged: (v) => _address((a) => a.copyWith(fullAddress: v)),
        ),
        DraftText(
          label: l.street,
          value: a.street,
          onChanged: (v) => _address((a) => a.copyWith(street: v)),
        ),
        DraftText(
          label: l.landmark,
          value: a.landmark,
          onChanged: (v) => _address((a) => a.copyWith(landmark: v)),
        ),
        DraftText(
          label: l.floor,
          value: a.floorLabel,
          onChanged: (v) => _address((a) => a.copyWith(floorLabel: v)),
        ),
        DraftText(
          label: l.directions,
          value: a.directions,
          maxLines: 2,
          onChanged: (v) => _address((a) => a.copyWith(directions: v)),
        ),
        if (a.hasExactGps)
          BmBanner(
            message: l.gpsAdded,
            tone: BmTone.success,
            icon: Icons.my_location_rounded,
            action: BmLink(
              label: l.gpsRemove,
              onTap: () => _address((a) => a.copyWith(hasExactGps: false, gps: const Opt(null))),
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BmButton(
                label: l.atProperty,
                icon: Icons.my_location_rounded,
                variant: BmButtonVariant.outline,
                size: BmButtonSize.medium,
                loading: _locating,
                onPressed: _useGps,
              ),
              const Gap.x1(),
              Text(l.atPropertyHint, style: context.text.bodySmall),
            ],
          ),
        BmSwitchTile(
          title: l.showFullAddress,
          subtitle: a.showFullAddress ? null : l.showFullAddressOff,
          value: a.showFullAddress,
          onChanged: (v) => _address((a) => a.copyWith(showFullAddress: v)),
        ),
      ]),
    );
  }
}

/// 2. Top location keyword and 1 to 5 moderated search aliases (BR-32).
class KeywordsSection extends StatefulWidget {
  const KeywordsSection({super.key, required this.c, required this.edit});

  final ListingContent c;
  final Edit edit;

  @override
  State<KeywordsSection> createState() => _KeywordsSectionState();
}

class _KeywordsSectionState extends State<KeywordsSection> {
  final TextEditingController _alias = TextEditingController();

  @override
  void dispose() {
    _alias.dispose();
    super.dispose();
  }

  void _add() {
    final value = _alias.text.trim();
    final aliases = widget.c.aliases;
    final duplicate = aliases.any((a) => a.toLowerCase() == value.toLowerCase());
    if (value.isEmpty || duplicate || aliases.length >= ListingLimits.maxAliases) return;
    widget.edit((c) => c.copyWith(aliases: [...c.aliases, value]));
    _alias.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final aliases = widget.c.aliases;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        DraftText(
          label: l.keyword,
          hint: l.keywordHint,
          value: widget.c.keyword,
          optional: false,
          maxLength: ListingLimits.aliasMax,
          capitalization: TextCapitalization.words,
          onChanged: (v) => widget.edit((c) => c.copyWith(keyword: v)),
        ),
        Text('${l.aliases}  (${aliases.length}/${ListingLimits.maxAliases})', style: context.text.labelLarge),
        if (aliases.isNotEmpty)
          BmChipWrap(
            children: [
              for (final alias in aliases)
                InputChip(
                  label: Text(alias),
                  deleteButtonTooltipMessage: l.remove,
                  onDeleted: () => widget.edit((c) => c.copyWith(aliases: [...c.aliases]..remove(alias))),
                ),
            ],
          ),
        if (aliases.length < ListingLimits.maxAliases)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: BmTextField(
                  label: l.aliasField,
                  hint: l.aliasesHint,
                  controller: _alias,
                  maxLength: ListingLimits.aliasMax,
                  textCapitalization: TextCapitalization.words,
                  onSubmitted: (_) => _add(),
                ),
              ),
              const Gap.x2(),
              Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: BmIconButton(icon: Icons.add_circle_rounded, tooltip: l.aliasAdd, onPressed: _add),
              ),
            ],
          ),
        Text(l.aliasNote, style: context.text.bodySmall),
      ]),
    );
  }
}

/// 3. Up to 10 nearby places with a category and a distance band.
class NearbySection extends StatelessWidget {
  const NearbySection({super.key, required this.c, required this.edit});

  final ListingContent c;
  final Edit edit;

  Future<void> _add(BuildContext context) async {
    final place = await BmSheet.show<NearbyPlace>(
      context,
      title: PostL10n.of(context).nearbyAdd,
      builder: (_) => const _NearbyForm(),
    );
    if (place != null) edit((c) => c.copyWith(nearby: [...c.nearby, place]));
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final core = context.core;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final place in c.nearby)
          BmListRow(
            icon: Icons.place_outlined,
            title: place.name,
            subtitle: '${core.nearbyLabel(place.category.name)}  ·  ${core.bandLabel(place.band.name)}',
            trailing: BmIconButton(
              icon: Icons.close_rounded,
              tooltip: l.remove,
              onPressed: () => edit((c) => c.copyWith(nearby: [...c.nearby]..remove(place))),
            ),
          ),
        if (c.nearby.length < ListingLimits.maxNearbyPlaces)
          BmButton(
            label: l.nearbyAdd,
            icon: Icons.add_rounded,
            variant: BmButtonVariant.outline,
            size: BmButtonSize.medium,
            onPressed: () => _add(context),
          ),
        const Gap.x2(),
        Text(l.nearbyLimit, style: context.text.bodySmall),
      ],
    );
  }
}

class _NearbyForm extends ConsumerStatefulWidget {
  const _NearbyForm();

  @override
  ConsumerState<_NearbyForm> createState() => _NearbyFormState();
}

/// Name a nearby place by picking it from the BricksMela list of localities,
/// landmarks and areas, or by typing it; typed places go to staff to add to
/// the list (LIST-10).
class _NearbyFormState extends ConsumerState<_NearbyForm> {
  static const Duration _pause = Duration(milliseconds: 300);
  static const Set<PlaceKind> _kinds = {PlaceKind.locality, PlaceKind.landmark, PlaceKind.area};

  final TextEditingController _name = TextEditingController();
  NearbyCategory _category = NearbyCategory.metro;
  DistanceBand _band = DistanceBand.km05to1;
  SearchPlace? _picked;
  List<SearchPlace> _suggestions = const [];
  Timer? _debounce;
  int _asked = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _name.dispose();
    super.dispose();
  }

  void _changed(String text) {
    // Editing a picked name makes it a typed place again.
    if (_picked != null && text != _picked!.name) _picked = null;
    _debounce?.cancel();
    final query = text.trim();
    if (query.length < 2 || _picked != null) {
      setState(() => _suggestions = const []);
      return;
    }
    setState(() {});
    _debounce = Timer(_pause, () => _suggest(query));
  }

  Future<void> _suggest(String query) async {
    final ask = ++_asked;
    try {
      final places = await ref.read(apiProvider).listings.suggestPlaces(query);
      // Only the newest answer counts; an older, slower one is dropped.
      if (!mounted || ask != _asked) return;
      setState(() => _suggestions = places.where((p) => _kinds.contains(p.kind)).take(6).toList());
    } on Object {
      // Offline or refused: typing still works, the place is sent as typed.
      if (mounted && ask == _asked) setState(() => _suggestions = const []);
    }
  }

  void _pick(SearchPlace place) {
    _debounce?.cancel();
    _asked++;
    setState(() {
      _picked = place;
      _suggestions = const [];
      _name.value = TextEditingValue(
        text: place.name,
        selection: TextSelection.collapsed(offset: place.name.length),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final core = context.core;
    final name = _name.text.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        BmTextField(
          label: l.nearbyName,
          hint: l.nearbyPickHint,
          controller: _name,
          autofocus: true,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          onChanged: _changed,
        ),
        if (_suggestions.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final p in _suggestions)
                BmListRow(
                  icon: Icons.place_outlined,
                  title: p.name,
                  subtitle: [core.placeKindLabel(p.kind.name), if (p.city.isNotEmpty) p.city].join('  ·  '),
                  onTap: () => _pick(p),
                ),
            ],
          ),
        if (name.isNotEmpty && _suggestions.isEmpty)
          Text(_picked != null ? l.nearbyFromList : l.nearbyTyped, style: context.text.bodySmall),
        ChipField<NearbyCategory>(
          label: l.nearbyCategory,
          options: NearbyCategory.values,
          labelOf: (v) => core.nearbyLabel(v.name),
          single: _category,
          clearable: false,
          onSingle: (v) => setState(() => _category = v!),
        ),
        ChipField<DistanceBand>(
          label: l.nearbyDistance,
          options: DistanceBand.values,
          labelOf: (v) => core.bandLabel(v.name),
          single: _band,
          clearable: false,
          onSingle: (v) => setState(() => _band = v!),
        ),
        BmButton(
          label: core.actionSave,
          onPressed: name.isEmpty
              ? null
              : () => Navigator.of(
                  context,
                ).pop(NearbyPlace(name: name, category: _category, band: _band, placeId: _picked?.id)),
        ),
      ]),
    );
  }
}

/// 5. Rooms and specifications; PG and hostel add room options (section 5.2).
class RoomsSection extends ConsumerWidget {
  const RoomsSection({super.key, required this.c, required this.edit});

  final ListingContent c;
  final Edit edit;

  void _option(String id, RoomOption Function(RoomOption o) change) =>
      edit((c) => c.copyWith(roomOptions: [for (final o in c.roomOptions) o.id == id ? change(o) : o]));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = PostL10n.of(context);
    final core = context.core;
    final catalog = ref.watch(catalogProvider).valueOrNull;
    final s = c.specs;
    void specs(RoomSpecs Function(RoomSpecs s) change) => edit((c) => c.copyWith(specs: change(c.specs)));
    final roommate = c.category == PropertyCategory.roommate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        if (c.hasRoomOptions) ...[
          Text(l.roomOptionsHint, style: context.text.bodySmall),
          for (final (i, o) in c.roomOptions.indexed)
            BmCard(
              elevated: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: spaced([
                  Row(
                    children: [
                      Expanded(child: Text(l.roomOption(i + 1), style: context.text.titleMedium)),
                      BmIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: l.remove,
                        onPressed: () => edit((c) => c.copyWith(roomOptions: [...c.roomOptions]..removeAt(i))),
                      ),
                    ],
                  ),
                  ChipField<SharingType>(
                    label: l.sharing,
                    options: SharingType.values,
                    labelOf: (v) => core.sharingLabel(v.name),
                    single: o.sharing,
                    onSingle: (v) => _option(o.id, (o) => o.copyWith(sharing: Opt(v))),
                  ),
                  MoneyField(
                    key: ValueKey('rent-${o.id}'),
                    label: l.rentPerPerson,
                    paise: o.rentPaise,
                    optional: false,
                    onChanged: (v) => _option(o.id, (o) => o.copyWith(rentPaise: Opt(v))),
                  ),
                  MoneyField(
                    key: ValueKey('dep-${o.id}'),
                    label: l.deposit,
                    paise: o.depositPaise,
                    optional: false,
                    onChanged: (v) => _option(o.id, (o) => o.copyWith(depositPaise: Opt(v))),
                  ),
                  Row(
                    children: [
                      Expanded(child: Text(l.beds, style: context.text.bodyLarge)),
                      // Beds can never go below zero.
                      BmStepper(
                        value: o.availableBeds,
                        decreaseLabel: core.decrease,
                        increaseLabel: core.increase,
                        onChanged: (v) => _option(o.id, (o) => o.copyWith(availableBeds: v)),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.facilities, style: context.text.labelLarge),
                      const Gap.x2(),
                      BmChipWrap(
                        children: [
                          BmChip(
                            label: core.flagLabel(FilterFlag.attachedWashroom.name),
                            selected: o.attachedWashroom,
                            onTap: () => _option(o.id, (o) => o.copyWith(attachedWashroom: !o.attachedWashroom)),
                          ),
                          BmChip(
                            label: core.flagLabel(FilterFlag.ac.name),
                            selected: o.ac,
                            onTap: () => _option(o.id, (o) => o.copyWith(ac: !o.ac)),
                          ),
                          BmChip(
                            label: l.facBalcony,
                            selected: o.balcony,
                            onTap: () => _option(o.id, (o) => o.copyWith(balcony: !o.balcony)),
                          ),
                          BmChip(
                            label: l.facStudyTable,
                            selected: o.studyTable,
                            onTap: () => _option(o.id, (o) => o.copyWith(studyTable: !o.studyTable)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          if (c.roomOptions.length < ListingLimits.maxRoomOptions)
            BmButton(
              label: l.roomOptionAdd,
              icon: Icons.add_rounded,
              variant: BmButtonVariant.outline,
              size: BmButtonSize.medium,
              onPressed: () => edit(
                (c) => c.copyWith(
                  roomOptions: [
                    ...c.roomOptions,
                    RoomOption(id: 'new-${newIdempotencyKey().substring(0, 12)}'),
                  ],
                ),
              ),
            ),
        ] else
          ChipField<BhkType>(
            label: l.bhk,
            options: roommate
                ? const [BhkType.privateRoom, BhkType.sharedRoom]
                : BhkType.values.where((b) => b != BhkType.privateRoom && b != BhkType.sharedRoom).toList(),
            labelOf: (v) => core.bhkLabel(v.name),
            single: s.bhk,
            onSingle: (v) => specs((s) => s.copyWith(bhk: Opt(v))),
          ),
        IntField(
          label: l.washrooms,
          value: s.washrooms,
          maxDigits: 2,
          onChanged: (v) => specs((s) => s.copyWith(washrooms: Opt(v))),
        ),
        IntField(
          label: l.area,
          value: s.areaSqft,
          maxDigits: 6,
          onChanged: (v) => specs((s) => s.copyWith(areaSqft: Opt(v))),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: IntField(
                label: l.floorNumber,
                value: s.floor,
                maxDigits: 3,
                onChanged: (v) => specs((s) => s.copyWith(floor: Opt(v))),
              ),
            ),
            const Gap.x3(),
            Expanded(
              child: IntField(
                label: l.totalFloors,
                value: s.totalFloors,
                maxDigits: 3,
                onChanged: (v) => specs((s) => s.copyWith(totalFloors: Opt(v))),
              ),
            ),
          ],
        ),
        IntField(
          label: l.age,
          value: s.propertyAgeYears,
          maxDigits: 3,
          onChanged: (v) => specs((s) => s.copyWith(propertyAgeYears: Opt(v))),
        ),
        DraftText(
          label: l.facing,
          value: s.facing,
          onChanged: (v) => specs((s) => s.copyWith(facing: v)),
        ),
        if (catalog != null)
          ChipField<String>(
            label: l.amenities,
            options: [for (final a in catalog.amenities) a.code],
            labelOf: catalog.amenityLabel,
            multi: c.amenities,
            onMulti: (v) => edit((c) => c.copyWith(amenities: v)),
          ),
      ]),
    );
  }
}

/// 6. Furnishing level and, when furnished, the checklist of items.
class FurnishingSection extends ConsumerWidget {
  const FurnishingSection({super.key, required this.c, required this.edit});

  final ListingContent c;
  final Edit edit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = PostL10n.of(context);
    final catalog = ref.watch(catalogProvider).valueOrNull;
    final furnished = c.furnishing == Furnishing.furnished || c.furnishing == Furnishing.semiFurnished;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        ChipField<Furnishing>(
          label: l.furnishing,
          options: Furnishing.values,
          labelOf: (v) => context.core.furnishingLabel(v.name),
          single: c.furnishing,
          onSingle: (v) => edit(
            (c) => c.copyWith(
              furnishing: Opt(v),
              furnishingItems: v == Furnishing.unfurnished || v == null ? const {} : null,
            ),
          ),
        ),
        if (furnished && catalog != null)
          ChipField<String>(
            label: l.furnishingItems,
            options: [for (final i in catalog.furnishingItems) i.code],
            labelOf: catalog.furnishingLabel,
            multi: c.furnishingItems,
            onMulti: (v) => edit((c) => c.copyWith(furnishingItems: v)),
          ),
      ]),
    );
  }
}

/// 7. Food, for PG, hostel and room / roommate only.
class FoodSection extends StatelessWidget {
  const FoodSection({super.key, required this.c, required this.edit});

  final ListingContent c;
  final Edit edit;

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final core = context.core;
    final f = c.food;
    void food(FoodInfo Function(FoodInfo f) change) => edit((c) => c.copyWith(food: change(c.food)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        ChipField<FoodAvailability>(
          label: l.foodAvailability,
          options: FoodAvailability.values,
          labelOf: (v) => core.foodLabel(v.name),
          single: f.availability,
          onSingle: (v) => food(
            (f) => v == FoodAvailability.notAvailable || v == null
                ? FoodInfo(availability: v)
                : f.copyWith(availability: Opt(v)),
          ),
        ),
        if (f.isOffered) ...[
          ChipField<MealType>(
            label: l.meals,
            options: MealType.values,
            labelOf: (v) => core.mealLabel(v.name),
            multi: f.meals,
            onMulti: (v) => food((f) => f.copyWith(meals: v)),
          ),
          ChipField<DietType>(
            label: l.diet,
            options: DietType.values,
            labelOf: (v) => core.dietLabel(v.name),
            single: f.diet,
            onSingle: (v) => food((f) => f.copyWith(diet: Opt(v))),
          ),
          if (f.availability == FoodAvailability.extraCost)
            MoneyField(
              label: l.foodCost,
              paise: f.extraCostPaise,
              onChanged: (v) => food((f) => f.copyWith(extraCostPaise: Opt(v))),
            ),
        ],
      ]),
    );
  }
}

/// 8. Rent and charges. Brokerage is required for brokers (BR-06).
class RentSection extends StatelessWidget {
  const RentSection({super.key, required this.c, required this.edit, required this.role});

  final ListingContent c;
  final Edit edit;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final r = c.rent;
    void rent(RentInfo Function(RentInfo r) change) => edit((c) => c.copyWith(rent: change(c.rent)));
    final rentBad = r.rentPaise != null && !ListingValidator.rentInRange(r.rentPaise!);
    final depositBad =
        r.rentPaise != null &&
        r.depositPaise != null &&
        !ListingValidator.depositInRange(r.depositPaise!, r.rentPaise!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        if (!c.hasRoomOptions) ...[
          MoneyField(
            label: l.rent,
            paise: r.rentPaise,
            optional: false,
            helper: l.rentHelper,
            errorText: rentBad ? l.rentRangeError : null,
            onChanged: (v) => rent((r) => r.copyWith(rentPaise: Opt(v))),
          ),
          MoneyField(
            label: l.deposit,
            paise: r.depositPaise,
            optional: false,
            helper: l.depositHelper,
            errorText: depositBad ? l.depositRangeError : null,
            onChanged: (v) => rent((r) => r.copyWith(depositPaise: Opt(v))),
          ),
        ],
        DraftText(
          label: l.depositTerms,
          value: r.depositTerms,
          maxLines: 2,
          onChanged: (v) => rent((r) => r.copyWith(depositTerms: v)),
        ),
        IntField(
          label: l.advanceMonths,
          value: r.advanceRentMonths,
          maxDigits: 2,
          onChanged: (v) => rent((r) => r.copyWith(advanceRentMonths: Opt(v))),
        ),
        YesNoField(
          label: l.firstMonth,
          value: r.firstMonthAtMoveIn,
          onChanged: (v) => rent((r) => r.copyWith(firstMonthAtMoveIn: Opt(v))),
        ),
        YesNoField(
          label: l.electricity,
          value: r.electricityIncluded,
          required: true,
          onChanged: (v) => rent((r) => r.copyWith(electricityIncluded: Opt(v))),
        ),
        if (r.electricityIncluded == false)
          DraftText(
            label: l.electricityNote,
            hint: l.electricityNoteHint,
            value: r.electricityNote,
            onChanged: (v) => rent((r) => r.copyWith(electricityNote: v)),
          ),
        YesNoField(
          label: l.maintenance,
          value: r.maintenanceIncluded,
          onChanged: (v) => rent(
            (r) => r.copyWith(maintenanceIncluded: Opt(v), maintenancePaise: v == true ? const Opt(null) : null),
          ),
        ),
        if (r.maintenanceIncluded == false)
          MoneyField(
            label: l.maintenanceAmount,
            paise: r.maintenancePaise,
            onChanged: (v) => rent((r) => r.copyWith(maintenancePaise: Opt(v))),
          ),
        DraftText(
          label: l.water,
          value: r.waterNote,
          onChanged: (v) => rent((r) => r.copyWith(waterNote: v)),
        ),
        MoneyField(
          label: l.oneTime,
          paise: r.oneTimeChargesPaise,
          onChanged: (v) => rent((r) => r.copyWith(oneTimeChargesPaise: Opt(v))),
        ),
        YesNoField(
          label: l.negotiable,
          value: r.negotiable,
          onChanged: (v) => rent((r) => r.copyWith(negotiable: Opt(v))),
        ),
        if (role == UserRole.broker) BmBanner(message: l.brokerageRequired, tone: BmTone.warning),
        MoneyField(
          label: l.brokerage,
          paise: r.brokeragePaise,
          optional: role != UserRole.broker,
          onChanged: (v) => rent((r) => r.copyWith(brokeragePaise: Opt(v))),
        ),
        DraftText(
          label: l.brokerageNote,
          hint: l.brokerageNoteHint,
          value: r.brokerageNote,
          onChanged: (v) => rent((r) => r.copyWith(brokerageNote: v)),
        ),
      ]),
    );
  }
}

/// 9. Move-in cost, calculated from the charges without double counting.
class MoveInSection extends StatelessWidget {
  const MoveInSection({super.key, required this.c, required this.role});

  final ListingContent c;
  final UserRole role;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MoveInCard(cost: MoveInCalculator.compute(c, publisherRole: role)),
      const Gap.x2(),
      Text(PostL10n.of(context).moveInExplain, style: context.text.bodySmall),
    ],
  );
}

/// 10. House rules and who can stay. Discriminatory rules are not accepted.
class RulesSection extends StatelessWidget {
  const RulesSection({super.key, required this.c, required this.edit});

  final ListingContent c;
  final Edit edit;

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final core = context.core;
    final r = c.rules;
    void rules(HouseRules Function(HouseRules r) change) => edit((c) => c.copyWith(rules: change(c.rules)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        ChipField<TenantPreference>(
          label: l.whoCanStay,
          options: TenantPreference.values,
          labelOf: (v) => core.preferenceLabel(v.name),
          multi: r.whoCanStay,
          onMulti: (v) => rules((r) => r.copyWith(whoCanStay: v)),
        ),
        if (c.category?.isSharedHousing ?? false)
          ChipField<GenderPreference>(
            label: l.genderFor,
            options: GenderPreference.values,
            labelOf: (v) => core.genderLabel(v.name),
            single: r.gender,
            onSingle: (v) => rules((r) => r.copyWith(gender: Opt(v))),
          ),
        Column(
          children: [
            YesNoField(
              label: l.ruleCouples,
              value: r.unmarriedCouples,
              onChanged: (v) => rules((r) => r.copyWith(unmarriedCouples: Opt(v))),
            ),
            YesNoField(
              label: l.ruleVisitors,
              value: r.visitors,
              onChanged: (v) => rules((r) => r.copyWith(visitors: Opt(v))),
            ),
            YesNoField(
              label: l.ruleOvernight,
              value: r.overnightGuests,
              onChanged: (v) => rules((r) => r.copyWith(overnightGuests: Opt(v))),
            ),
            YesNoField(
              label: l.ruleSmoking,
              value: r.smoking,
              onChanged: (v) => rules((r) => r.copyWith(smoking: Opt(v))),
            ),
            YesNoField(
              label: l.ruleAlcohol,
              value: r.alcohol,
              onChanged: (v) => rules((r) => r.copyWith(alcohol: Opt(v))),
            ),
            YesNoField(
              label: l.rulePets,
              value: r.pets,
              onChanged: (v) => rules((r) => r.copyWith(pets: Opt(v))),
            ),
            YesNoField(
              label: l.ruleNonVeg,
              value: r.nonVegCooking,
              onChanged: (v) => rules((r) => r.copyWith(nonVegCooking: Opt(v))),
            ),
            YesNoField(
              label: l.ruleOwner,
              value: r.ownerOnPremises,
              onChanged: (v) => rules((r) => r.copyWith(ownerOnPremises: Opt(v))),
            ),
          ],
        ),
        DraftText(
          label: l.otherRules,
          value: r.otherRules,
          maxLines: 3,
          maxLength: 500,
          onChanged: (v) => rules((r) => r.copyWith(otherRules: v)),
        ),
        Text(l.rulesLawful, style: context.text.bodySmall),
      ]),
    );
  }
}

/// 11. Gate timings: required for every property type.
class GateSection extends StatelessWidget {
  const GateSection({super.key, required this.c, required this.edit});

  final ListingContent c;
  final Edit edit;

  Future<void> _pick(BuildContext context, int? current, void Function(int minutes) onPicked) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (current ?? 360) ~/ 60, minute: (current ?? 360) % 60),
    );
    if (picked != null) onPicked(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final g = c.gate;
    void gate(GateTimings Function(GateTimings g) change) => edit((c) => c.copyWith(gate: change(c.gate)));
    Widget time(String label, int? minutes, void Function(int) onPicked) => Expanded(
      child: BmButton(
        label: '$label: ${minutes == null ? l.pickTime : BmFormat.minutesOfDay(minutes)}',
        variant: BmButtonVariant.outline,
        size: BmButtonSize.medium,
        onPressed: () => _pick(context, minutes, onPicked),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        YesNoField(
          label: l.access24,
          value: g.access24h,
          required: true,
          onChanged: (v) => gate((g) => v == true ? const GateTimings(access24h: true) : g.copyWith(access24h: Opt(v))),
        ),
        if (g.access24h == false) ...[
          Row(
            children: [
              time(l.gateOpens, g.opensAtMinutes, (m) => gate((g) => g.copyWith(opensAtMinutes: Opt(m)))),
              const Gap.x3(),
              time(l.gateCloses, g.closesAtMinutes, (m) => gate((g) => g.copyWith(closesAtMinutes: Opt(m)))),
            ],
          ),
          DraftText(
            label: l.gateNotes,
            value: g.notes,
            maxLines: 2,
            onChanged: (v) => gate((g) => g.copyWith(notes: v)),
          ),
        ],
      ]),
    );
  }
}

/// 12. Rental terms: available from today to 90 days ahead; agreements of
/// at most 11 months (BR-25).
class TermsSection extends StatelessWidget {
  const TermsSection({super.key, required this.c, required this.edit});

  final ListingContent c;
  final Edit edit;

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    final t = c.terms;
    void terms(RentalTerms Function(RentalTerms t) change) => edit((c) => c.copyWith(terms: change(c.terms)));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = today.add(const Duration(days: ListingLimits.availableFromMaxDaysAhead));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced([
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.availableFrom, style: context.text.labelLarge),
            const Gap.x2(),
            BmButton(
              label: t.availableFrom == null ? l.pickDate : BmFormat.date(t.availableFrom!),
              icon: Icons.event_rounded,
              variant: BmButtonVariant.outline,
              size: BmButtonSize.medium,
              onPressed: () async {
                final current = t.availableFrom;
                final picked = await showDatePicker(
                  context: context,
                  firstDate: today,
                  lastDate: last,
                  initialDate: current == null || current.isBefore(today) || current.isAfter(last) ? today : current,
                );
                if (picked != null) terms((t) => t.copyWith(availableFrom: Opt(picked)));
              },
            ),
            const Gap.x1(),
            Text(l.availableFromHint, style: context.text.bodySmall),
          ],
        ),
        ChipField<int>(
          label: l.agreementMonths,
          options: [for (var m = 1; m <= ListingLimits.maxAgreementMonths; m++) m],
          labelOf: (m) => '$m',
          single: t.agreementMonths,
          onSingle: (v) => terms((t) => t.copyWith(agreementMonths: Opt(v))),
        ),
        IntField(
          label: l.lockIn,
          value: t.lockInMonths,
          maxDigits: 2,
          onChanged: (v) => terms((t) => t.copyWith(lockInMonths: Opt(v))),
        ),
        IntField(
          label: l.notice,
          value: t.noticeDays,
          maxDigits: 3,
          onChanged: (v) => terms((t) => t.copyWith(noticeDays: Opt(v))),
        ),
        DraftText(
          label: l.callWindow,
          hint: l.callWindowHint,
          value: t.callWindow,
          maxLength: 60,
          onChanged: (v) => terms((t) => t.copyWith(callWindow: v)),
        ),
      ]),
    );
  }
}

/// 13. Optional description of up to 2,000 characters.
class DescriptionSection extends StatelessWidget {
  const DescriptionSection({super.key, required this.c, required this.edit});

  final ListingContent c;
  final Edit edit;

  @override
  Widget build(BuildContext context) {
    final l = PostL10n.of(context);
    return DraftText(
      label: l.description,
      hint: l.descriptionHint,
      value: c.description,
      maxLines: 8,
      maxLength: ListingLimits.descriptionMax,
      onChanged: (v) => edit((c) => c.copyWith(description: v)),
    );
  }
}
