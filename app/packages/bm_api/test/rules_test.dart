import 'package:bm_api/bm_api.dart';
import 'package:bm_api/src/http/codec.dart';
import 'package:flutter_test/flutter_test.dart';

const _plan7 = Plan(
  code: 't7',
  audience: PlanAudience.tenant,
  days: 7,
  shownPaise: 30000,
  pricePaise: 5000,
  priceVersion: 1,
);
const _plan30 = Plan(
  code: 't30',
  audience: PlanAudience.tenant,
  days: 30,
  shownPaise: 50000,
  pricePaise: 10000,
  priceVersion: 1,
);

ListingContent _flat(DateTime now) => ListingContent(
  category: PropertyCategory.flat,
  name: 'Sunrise Residency',
  address: const ListingAddress(fullAddress: '12 Lake Road', pincode: '700091', locality: 'Salt Lake', city: 'Kolkata'),
  keyword: 'Salt Lake',
  aliases: const ['Bidhannagar'],
  photos: const [ListingPhoto(id: 'p1', label: PhotoLabel.mainRoom)],
  specs: const RoomSpecs(bhk: BhkType.bhk2),
  furnishing: Furnishing.semiFurnished,
  rent: const RentInfo(rentPaise: 1500000, depositPaise: 3000000, electricityIncluded: false),
  rules: const HouseRules(whoCanStay: {TenantPreference.family}),
  gate: const GateTimings(access24h: true),
  terms: RentalTerms(availableFrom: now, agreementMonths: 11),
);

List<ListingIssue> _issues(ListingContent c, DateTime now, [UserRole role = UserRole.owner]) =>
    ListingValidator.validate(c, role: role, now: now);

void main() {
  group('GST and pricing (BR-18, BR-19)', () {
    test('launch prices: 50 + 9 = 59 and 100 + 18 = 118; reference 354 and 590', () {
      final seven = Pricing.quote(_plan7, gstRateBasisPoints: 1800);
      final thirty = Pricing.quote(_plan30, gstRateBasisPoints: 1800);
      expect((seven.gstPaise, seven.totalPaise, seven.shownTotalPaise), (900, 5900, 35400));
      expect((thirty.gstPaise, thirty.totalPaise, thirty.shownTotalPaise), (1800, 11800, 59000));
    });

    test('GST is calculated after the discount', () {
      const promo = PromoOffer(code: 'WELCOME10', kind: PromoKind.percentOff, value: 10);
      final q = Pricing.quote(_plan30, gstRateBasisPoints: 1800, promo: promo);
      expect((q.discountPaise, q.taxablePaise, q.gstPaise, q.totalPaise), (1000, 9000, 1620, 10620));
    });

    test('a flat discount never exceeds the price; a free trial is a zero order', () {
      const big = PromoOffer(code: 'BIG', kind: PromoKind.flatOff, value: 999999);
      expect(Pricing.quote(_plan7, gstRateBasisPoints: 1800, promo: big).totalPaise, 0);
      const trial = PromoOffer(code: 'TRIAL', kind: PromoKind.freeTrial, value: 0);
      expect(Pricing.quote(_plan7, gstRateBasisPoints: 1800, promo: trial).isFree, isTrue);
    });

    test('extra days add days, not discount', () {
      const extra = PromoOffer(code: 'EXTRA3', kind: PromoKind.extraDays, value: 3);
      final q = Pricing.quote(_plan7, gstRateBasisPoints: 1800, promo: extra);
      expect((q.days + q.extraDays, q.totalPaise), (10, 5900));
    });

    test('CGST + SGST in the same state, IGST otherwise, always adding up', () {
      expect(Gst.split(1800, sameState: true), (cgst: 900, sgst: 900, igst: 0));
      expect(Gst.split(1800, sameState: false), (cgst: 0, sgst: 0, igst: 1800));
      final odd = Gst.split(1621, sameState: true);
      expect(odd.cgst + odd.sgst, 1621);
    });
  });

  group('Plan timing in IST (BR-14)', () {
    test('the IST calendar date changes at 6:30 pm UTC', () {
      expect(PlanClock.istDate(DateTime.utc(2026, 11, 1, 18, 29, 59)), DateTime.utc(2026, 11, 1));
      expect(PlanClock.istDate(DateTime.utc(2026, 11, 1, 18, 30)), DateTime.utc(2026, 11, 2));
      expect(PlanClock.istDate(DateTime.utc(2026, 12, 31, 18, 30)), DateTime.utc(2027, 1, 1));
    });

    test('days left counts today and is zero once ended', () {
      final end = DateTime.utc(2026, 11, 8, 18, 29, 59);
      final e = Entitlement(
        audience: PlanAudience.tenant,
        status: EntitlementStatus.active,
        planDays: 7,
        autoRenew: false,
        endsAt: end,
      );
      expect(e.daysLeft(end.subtract(const Duration(hours: 1))), 1);
      expect(e.daysLeft(end.subtract(const Duration(days: 2, hours: 1))), 3);
      expect(e.daysLeft(end.add(const Duration(seconds: 1))), 0);
    });
  });

  group('Listing limits (section 5.3): just inside passes, just outside fails', () {
    final now = DateTime(2026, 11, 16, 9);

    test('a complete listing has no issues', () => expect(_issues(_flat(now), now), isEmpty));

    test('rent 500 to 10,00,000 and deposit 0 to 24 x rent', () {
      expect(ListingValidator.rentInRange(50000), isTrue);
      expect(ListingValidator.rentInRange(49999), isFalse);
      expect(ListingValidator.rentInRange(100000000), isTrue);
      expect(ListingValidator.rentInRange(100000001), isFalse);
      expect(ListingValidator.depositInRange(24000000, 1000000), isTrue);
      expect(ListingValidator.depositInRange(24000001, 1000000), isFalse);
      expect(ListingValidator.depositInRange(-1, 1000000), isFalse);
    });

    test('agreement up to 11 months; available from today to 90 days ahead', () {
      final base = _flat(now);
      ListingContent at(int days) => base.copyWith(
        terms: base.terms.copyWith(availableFrom: Opt(now.add(Duration(days: days)))),
      );
      expect(
        _issues(base.copyWith(terms: base.terms.copyWith(agreementMonths: const Opt(12))), now),
        contains(ListingIssue.agreementTooLong),
      );
      expect(_issues(at(90), now), isEmpty);
      expect(_issues(at(91), now), contains(ListingIssue.availableFromOutOfRange));
      expect(_issues(at(-1), now), contains(ListingIssue.availableFromOutOfRange));
    });

    test('1 to 5 aliases of at most 40 characters; 1 to 10 photos', () {
      final base = _flat(now);
      expect(_issues(base.copyWith(aliases: const []), now), contains(ListingIssue.aliasesMissing));
      expect(_issues(base.copyWith(aliases: List.filled(6, 'a')), now), contains(ListingIssue.tooManyAliases));
      expect(_issues(base.copyWith(aliases: ['x' * 41]), now), contains(ListingIssue.aliasTooLong));
      expect(_issues(base.copyWith(photos: const []), now), contains(ListingIssue.photoMissing));
      final eleven = [for (var i = 0; i < 11; i++) ListingPhoto(id: 'p$i', label: PhotoLabel.mainRoom)];
      expect(_issues(base.copyWith(photos: eleven), now), contains(ListingIssue.tooManyPhotos));
    });

    test('brokers must disclose brokerage; tenants post Room / Roommate only (LIST-02)', () {
      expect(_issues(_flat(now), now, UserRole.broker), contains(ListingIssue.brokerageMissing));
      expect(_issues(_flat(now), now, UserRole.tenant), contains(ListingIssue.categoryNotAllowed));
    });

    test('a PG needs at least one complete room option', () {
      final pg = _flat(
        now,
      ).copyWith(category: const Opt(PropertyCategory.pg), rent: const RentInfo(electricityIncluded: true));
      expect(_issues(pg, now), contains(ListingIssue.roomOptionMissing));
      const option = RoomOption(
        id: 'o1',
        sharing: SharingType.single,
        rentPaise: 600000,
        depositPaise: 600000,
        availableBeds: 2,
      );
      expect(_issues(pg.copyWith(roomOptions: const [option]), now), isEmpty);
    });
  });

  group('PG room options (section 5.2)', () {
    const options = [
      RoomOption(id: 'a', sharing: SharingType.single, rentPaise: 900000, depositPaise: 900000),
      RoomOption(id: 'b', sharing: SharingType.twoSharing, rentPaise: 600000, depositPaise: 600000, availableBeds: 2),
      RoomOption(id: 'c', sharing: SharingType.threeSharing, rentPaise: 450000, depositPaise: 450000),
    ];
    const pg = ListingContent(category: PropertyCategory.pg, roomOptions: options);

    test('"From" price is the lowest rent among options with a free bed', () => expect(pg.displayRentPaise, 600000));

    test('with no free bed there is no "From" price', () {
      final full = pg.copyWith(roomOptions: [for (final o in options) o.copyWith(availableBeds: 0)]);
      expect(full.displayRentPaise, isNull);
    });
  });

  test('Listing strength: photos give 8% each, full 40% at 5 or more (section 5.4)', () {
    ListingContent withPhotos(int n) => ListingContent(
      photos: [for (var i = 0; i < n; i++) ListingPhoto(id: '$i', label: PhotoLabel.mainRoom)],
    );
    expect([0, 1, 5, 9].map((n) => ListingStrength.compute(withPhotos(n))), [0, 8, 40, 40]);
    expect(ListingStrength.compute(_flat(DateTime(2026))), inInclusiveRange(0, 100));
  });

  group('Move-in cost (LIST-07)', () {
    const base = ListingContent(
      category: PropertyCategory.flat,
      rent: RentInfo(rentPaise: 1500000, depositPaise: 3000000),
    );

    test('unknown amounts are "not stated", never zero', () {
      final cost = MoveInCalculator.compute(base, publisherRole: UserRole.owner);
      expect(cost.items[MoveInItem.deposit], 3000000);
      expect(
        cost.notStated,
        containsAll([MoveInItem.advanceRent, MoveInItem.firstMonthRent, MoveInItem.oneTimeCharges]),
      );
    });

    test('deposit + first month + one-time charges', () {
      final c = base.copyWith(
        rent: base.rent.copyWith(
          advanceRentMonths: const Opt(0),
          firstMonthAtMoveIn: const Opt(true),
          oneTimeChargesPaise: const Opt(200000),
        ),
      );
      final cost = MoveInCalculator.compute(c, publisherRole: UserRole.owner);
      expect((cost.totalPaise, cost.isComplete), (4700000, true));
    });

    test('advance rent is not double counted with the first month', () {
      final c = base.copyWith(
        rent: base.rent.copyWith(
          advanceRentMonths: const Opt(2),
          firstMonthAtMoveIn: const Opt(true),
          oneTimeChargesPaise: const Opt(0),
        ),
      );
      final cost = MoveInCalculator.compute(c, publisherRole: UserRole.owner);
      expect(cost.items.containsKey(MoveInItem.firstMonthRent), isFalse);
      expect(cost.totalPaise, 6000000);
    });

    test('a broker listing without an amount shows brokerage as not stated', () {
      expect(MoveInCalculator.compute(base, publisherRole: UserRole.broker).notStated, contains(MoveInItem.brokerage));
    });
  });

  group('Status changes (section 5.9)', () {
    test('Rejected is final: it may only be deleted', () {
      for (final to in ListingStatus.values) {
        expect(ListingTransitions.allowed(ListingStatus.rejected, to), to == ListingStatus.deleted, reason: to.name);
      }
      expect(ListingTransitions.canEdit(ListingStatus.rejected), isFalse);
    });

    test('a draft cannot go live without review', () {
      expect(ListingTransitions.allowed(ListingStatus.draft, ListingStatus.live), isFalse);
      expect(ListingTransitions.allowed(ListingStatus.draft, ListingStatus.pendingReview), isTrue);
      expect(ListingTransitions.allowed(ListingStatus.pendingReview, ListingStatus.live), isTrue);
    });

    test('publisher actions match the status', () {
      expect(ListingTransitions.actionsFor(ListingStatus.live), {
        ListingAction.confirmAvailable,
        ListingAction.pause,
        ListingAction.markRented,
      });
      expect(ListingTransitions.actionsFor(ListingStatus.pausedByPublisher), {ListingAction.resume});
      expect(ListingTransitions.actionsFor(ListingStatus.rented), {ListingAction.relist});
      expect(ListingTransitions.actionsFor(ListingStatus.rejected), isEmpty);
    });
  });

  test('Edits to a live listing (section 5.8): only location and keyword edits need review', () {
    final base = _flat(DateTime(2026, 11, 16));
    expect(EditImpact.needsReview(base, base.copyWith(category: const Opt(PropertyCategory.house))), isTrue);
    expect(EditImpact.needsReview(base, base.copyWith(address: base.address.copyWith(pincode: '700156'))), isTrue);
    expect(EditImpact.needsReview(base, base.copyWith(keyword: 'New Town')), isTrue);
    expect(EditImpact.needsReview(base, base.copyWith(aliases: const ['Sector V'])), isTrue);
    expect(
      EditImpact.needsReview(base, base.copyWith(rent: base.rent.copyWith(rentPaise: const Opt(1600000)))),
      isFalse,
    );
    expect(EditImpact.needsReview(base, base.copyWith(description: 'Updated')), isFalse);
  });

  test('Signature name match ignores capital letters and extra spaces (section 6.2)', () {
    expect(NameMatch.matches('  sumita   BHATTACHARYA ', 'Sumita Bhattacharya'), isTrue);
    expect(NameMatch.matches('Sumita B', 'Sumita Bhattacharya'), isFalse);
    expect(NameMatch.matches('', ''), isFalse);
  });

  test('Format checks: PIN code, mobile, GSTIN, promo code, email', () {
    expect(
      [Validators.pincode('700091'), Validators.pincode('012345'), Validators.pincode('70009')],
      [true, false, false],
    );
    expect([Validators.mobile('9830012345'), Validators.mobile('5830012345')], [true, false]);
    expect([Validators.gstin('19ABCDE1234F1Z5'), Validators.gstin('19ABCDE1234F1X5')], [true, false]);
    expect(
      [Validators.promoCode('WELCOME10'), Validators.promoCode('abc'), Validators.promoCode('BAD CODE')],
      [true, false, false],
    );
    expect([Validators.email('a@b.co'), Validators.email('a@b')], [true, false]);
  });

  test('Contact details are removed from free text', () {
    const text = 'Call me on 98300 12345 or mail owner@example.com, see www.example.com for more';
    final clean = ContactScrubber.scrub(text);
    expect(clean, allOf(isNot(contains('98300')), isNot(contains('@')), isNot(contains('www.'))));
    const plain = 'Bright 2 BHK with a balcony, rent 15000';
    expect(ContactScrubber.scrub(plain), plain);
  });

  group('Photo compression ladder (MEDIA-02)', () {
    test('starts at 1600 px quality 80 and ends at the 1080 px quality 60 floor', () {
      expect(PhotoRules.ladder.first, (longSidePx: 1600, quality: 80));
      expect(PhotoRules.ladder.last, (longSidePx: 1080, quality: 60));
      expect(PhotoRules.maxBytes, 102400);
    });

    test('returns the first step that fits in 100 KB', () async {
      var calls = 0;
      final bytes = await PhotoRules.compress((step) async {
        calls++;
        return List.filled(step.quality <= 65 ? 100000 : 150000, 0);
      });
      expect((bytes?.length, calls), (100000, 3));
    });

    test('a photo that cannot fit at the floor is not uploaded', () async {
      var calls = 0;
      final bytes = await PhotoRules.compress((step) async {
        calls++;
        return List.filled(PhotoRules.maxBytes + 1, 0);
      });
      expect((bytes, calls), (null, PhotoRules.ladder.length));
    });
  });

  test('move-in date and area filters travel to the server and back; 1,001 means more than 1,000', () {
    final f = SearchFilters(availableBy: DateTime(2026, 12, 5), areaMinSqft: 800, areaMaxSqft: 1500);
    final json = filtersToJson(f);
    expect(json['availableBy'], '2026-12-05');
    expect(json['areaMinSqft'], 800);
    final back = filtersFromJson(json);
    expect(back.availableBy, DateTime(2026, 12, 5));
    expect(back.areaMaxSqft, 1500);
    expect(back.activeCount, 2);
    expect(queryToParams(SearchQuery(filters: f))['availableBy'], '2026-12-05');
    expect(const SearchPage(items: [], total: 1000).totalIsCapped, isFalse);
    expect(const SearchPage(items: [], total: 1001).totalIsCapped, isTrue);
  });
}
