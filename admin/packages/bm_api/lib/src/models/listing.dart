import 'package:meta/meta.dart';

import 'enums.dart';

/// Wraps a nullable value for `copyWith`, so a field can be explicitly
/// cleared: `copyWith(rentPaise: Opt(null))`. Omitting the argument keeps
/// the current value.
@immutable
class Opt<T> {
  const Opt(this.value);
  final T? value;
}

T? _pick<T>(Opt<T>? next, T? current) => next == null ? current : next.value;

/// Section 1 of the listing form. The GPS point itself never leaves the
/// server; the app only knows whether one was given (BR-29).
@immutable
class ListingAddress {
  const ListingAddress({
    this.fullAddress = '',
    this.pincode = '',
    this.locality = '',
    this.city = '',
    this.district = '',
    this.state = '',
    this.street = '',
    this.landmark = '',
    this.floorLabel = '',
    this.directions = '',
    this.hasExactGps = false,
    this.showFullAddress = true,
    this.gps,
  });

  final String fullAddress;
  final String pincode;
  final String locality;
  final String city;
  final String district;
  final String state;
  final String street;
  final String landmark;
  final String floorLabel;
  final String directions;
  final bool hasExactGps;

  /// 'Show full address to subscribed tenants' (default on, LIST-14).
  final bool showFullAddress;

  /// The publisher's own position, captured with 'I am at the property'.
  /// Sent with the draft only; the server never returns it to anyone.
  final ({double lat, double lng})? gps;

  ListingAddress copyWith({
    String? fullAddress,
    String? pincode,
    String? locality,
    String? city,
    String? district,
    String? state,
    String? street,
    String? landmark,
    String? floorLabel,
    String? directions,
    bool? hasExactGps,
    bool? showFullAddress,
    Opt<({double lat, double lng})>? gps,
  }) => ListingAddress(
    fullAddress: fullAddress ?? this.fullAddress,
    pincode: pincode ?? this.pincode,
    locality: locality ?? this.locality,
    city: city ?? this.city,
    district: district ?? this.district,
    state: state ?? this.state,
    street: street ?? this.street,
    landmark: landmark ?? this.landmark,
    floorLabel: floorLabel ?? this.floorLabel,
    directions: directions ?? this.directions,
    hasExactGps: hasExactGps ?? this.hasExactGps,
    showFullAddress: showFullAddress ?? this.showFullAddress,
    gps: _pick(gps, this.gps),
  );
}

/// Section 5: rooms and specifications. Facilities such as lift or parking
/// are amenity codes on the listing so staff can extend the list (section 7).
@immutable
class RoomSpecs {
  const RoomSpecs({
    this.bhk,
    this.livingRooms,
    this.washrooms,
    this.areaSqft,
    this.floor,
    this.totalFloors,
    this.propertyAgeYears,
    this.capacity,
    this.facing = '',
  });

  final BhkType? bhk;
  final int? livingRooms;
  final int? washrooms;
  final int? areaSqft;
  final int? floor;
  final int? totalFloors;
  final int? propertyAgeYears;
  final int? capacity;
  final String facing;

  RoomSpecs copyWith({
    Opt<BhkType>? bhk,
    Opt<int>? livingRooms,
    Opt<int>? washrooms,
    Opt<int>? areaSqft,
    Opt<int>? floor,
    Opt<int>? totalFloors,
    Opt<int>? propertyAgeYears,
    Opt<int>? capacity,
    String? facing,
  }) => RoomSpecs(
    bhk: _pick(bhk, this.bhk),
    livingRooms: _pick(livingRooms, this.livingRooms),
    washrooms: _pick(washrooms, this.washrooms),
    areaSqft: _pick(areaSqft, this.areaSqft),
    floor: _pick(floor, this.floor),
    totalFloors: _pick(totalFloors, this.totalFloors),
    propertyAgeYears: _pick(propertyAgeYears, this.propertyAgeYears),
    capacity: _pick(capacity, this.capacity),
    facing: facing ?? this.facing,
  );
}

/// Section 7: food (PG, hostel, room / roommate).
@immutable
class FoodInfo {
  const FoodInfo({this.availability, this.meals = const {}, this.diet, this.extraCostPaise});

  final FoodAvailability? availability;
  final Set<MealType> meals;
  final DietType? diet;
  final int? extraCostPaise;

  bool get isOffered => availability == FoodAvailability.included || availability == FoodAvailability.extraCost;

  FoodInfo copyWith({
    Opt<FoodAvailability>? availability,
    Set<MealType>? meals,
    Opt<DietType>? diet,
    Opt<int>? extraCostPaise,
  }) => FoodInfo(
    availability: _pick(availability, this.availability),
    meals: meals ?? this.meals,
    diet: _pick(diet, this.diet),
    extraCostPaise: _pick(extraCostPaise, this.extraCostPaise),
  );
}

/// Section 8: rent and charges. All money is integer paise. A null amount
/// means 'not stated' and is never treated as zero (LIST-07).
@immutable
class RentInfo {
  const RentInfo({
    this.rentPaise,
    this.depositPaise,
    this.depositTerms = '',
    this.advanceRentMonths,
    this.firstMonthAtMoveIn,
    this.maintenanceIncluded,
    this.maintenancePaise,
    this.electricityIncluded,
    this.electricityNote = '',
    this.waterNote = '',
    this.oneTimeChargesPaise,
    this.negotiable,
    this.brokeragePaise,
    this.brokerageNote = '',
  });

  final int? rentPaise;
  final int? depositPaise;
  final String depositTerms;
  final int? advanceRentMonths;
  final bool? firstMonthAtMoveIn;
  final bool? maintenanceIncluded;
  final int? maintenancePaise;
  final bool? electricityIncluded;
  final String electricityNote;
  final String waterNote;
  final int? oneTimeChargesPaise;
  final bool? negotiable;

  /// Required for brokers: an amount or a stated method (BR-06).
  final int? brokeragePaise;
  final String brokerageNote;

  bool get hasBrokerageDisclosure => brokeragePaise != null || brokerageNote.trim().isNotEmpty;

  RentInfo copyWith({
    Opt<int>? rentPaise,
    Opt<int>? depositPaise,
    String? depositTerms,
    Opt<int>? advanceRentMonths,
    Opt<bool>? firstMonthAtMoveIn,
    Opt<bool>? maintenanceIncluded,
    Opt<int>? maintenancePaise,
    Opt<bool>? electricityIncluded,
    String? electricityNote,
    String? waterNote,
    Opt<int>? oneTimeChargesPaise,
    Opt<bool>? negotiable,
    Opt<int>? brokeragePaise,
    String? brokerageNote,
  }) => RentInfo(
    rentPaise: _pick(rentPaise, this.rentPaise),
    depositPaise: _pick(depositPaise, this.depositPaise),
    depositTerms: depositTerms ?? this.depositTerms,
    advanceRentMonths: _pick(advanceRentMonths, this.advanceRentMonths),
    firstMonthAtMoveIn: _pick(firstMonthAtMoveIn, this.firstMonthAtMoveIn),
    maintenanceIncluded: _pick(maintenanceIncluded, this.maintenanceIncluded),
    maintenancePaise: _pick(maintenancePaise, this.maintenancePaise),
    electricityIncluded: _pick(electricityIncluded, this.electricityIncluded),
    electricityNote: electricityNote ?? this.electricityNote,
    waterNote: waterNote ?? this.waterNote,
    oneTimeChargesPaise: _pick(oneTimeChargesPaise, this.oneTimeChargesPaise),
    negotiable: _pick(negotiable, this.negotiable),
    brokeragePaise: _pick(brokeragePaise, this.brokeragePaise),
    brokerageNote: brokerageNote ?? this.brokerageNote,
  );
}

/// Section 10: house rules and who can stay. A null answer is 'not stated'.
/// Rules based on religion, caste or community are not accepted (section 5.1).
@immutable
class HouseRules {
  const HouseRules({
    this.whoCanStay = const {},
    this.gender,
    this.unmarriedCouples,
    this.visitors,
    this.overnightGuests,
    this.smoking,
    this.alcohol,
    this.pets,
    this.nonVegCooking,
    this.ownerOnPremises,
    this.otherRules = '',
  });

  final Set<TenantPreference> whoCanStay;
  final GenderPreference? gender;
  final bool? unmarriedCouples;
  final bool? visitors;
  final bool? overnightGuests;
  final bool? smoking;
  final bool? alcohol;
  final bool? pets;
  final bool? nonVegCooking;
  final bool? ownerOnPremises;
  final String otherRules;

  HouseRules copyWith({
    Set<TenantPreference>? whoCanStay,
    Opt<GenderPreference>? gender,
    Opt<bool>? unmarriedCouples,
    Opt<bool>? visitors,
    Opt<bool>? overnightGuests,
    Opt<bool>? smoking,
    Opt<bool>? alcohol,
    Opt<bool>? pets,
    Opt<bool>? nonVegCooking,
    Opt<bool>? ownerOnPremises,
    String? otherRules,
  }) => HouseRules(
    whoCanStay: whoCanStay ?? this.whoCanStay,
    gender: _pick(gender, this.gender),
    unmarriedCouples: _pick(unmarriedCouples, this.unmarriedCouples),
    visitors: _pick(visitors, this.visitors),
    overnightGuests: _pick(overnightGuests, this.overnightGuests),
    smoking: _pick(smoking, this.smoking),
    alcohol: _pick(alcohol, this.alcohol),
    pets: _pick(pets, this.pets),
    nonVegCooking: _pick(nonVegCooking, this.nonVegCooking),
    ownerOnPremises: _pick(ownerOnPremises, this.ownerOnPremises),
    otherRules: otherRules ?? this.otherRules,
  );
}

/// Section 11: gate timings. Times are minutes after midnight (IST).
@immutable
class GateTimings {
  const GateTimings({this.access24h, this.opensAtMinutes, this.closesAtMinutes, this.notes = ''});

  final bool? access24h;
  final int? opensAtMinutes;
  final int? closesAtMinutes;
  final String notes;

  /// Answered when 24-hour access is Yes, or No with both gate times.
  bool get isAnswered => access24h == true || (access24h == false && opensAtMinutes != null && closesAtMinutes != null);

  GateTimings copyWith({Opt<bool>? access24h, Opt<int>? opensAtMinutes, Opt<int>? closesAtMinutes, String? notes}) =>
      GateTimings(
        access24h: _pick(access24h, this.access24h),
        opensAtMinutes: _pick(opensAtMinutes, this.opensAtMinutes),
        closesAtMinutes: _pick(closesAtMinutes, this.closesAtMinutes),
        notes: notes ?? this.notes,
      );
}

/// Section 12: rental terms. Agreements are at most 11 months (BR-25).
@immutable
class RentalTerms {
  const RentalTerms({
    this.availableFrom,
    this.agreementMonths,
    this.lockInMonths,
    this.noticeDays,
    this.callWindow = '',
  });

  final DateTime? availableFrom;
  final int? agreementMonths;
  final int? lockInMonths;
  final int? noticeDays;

  /// Optional 'best time to call', shown next to Show number.
  final String callWindow;

  RentalTerms copyWith({
    Opt<DateTime>? availableFrom,
    Opt<int>? agreementMonths,
    Opt<int>? lockInMonths,
    Opt<int>? noticeDays,
    String? callWindow,
  }) => RentalTerms(
    availableFrom: _pick(availableFrom, this.availableFrom),
    agreementMonths: _pick(agreementMonths, this.agreementMonths),
    lockInMonths: _pick(lockInMonths, this.lockInMonths),
    noticeDays: _pick(noticeDays, this.noticeDays),
    callWindow: callWindow ?? this.callWindow,
  );
}

/// One sharing type inside a PG or hostel listing (section 5.2).
@immutable
class RoomOption {
  const RoomOption({
    required this.id,
    this.sharing,
    this.rentPaise,
    this.depositPaise,
    this.availableBeds = 0,
    this.attachedWashroom = false,
    this.ac = false,
    this.balcony = false,
    this.studyTable = false,
  }) : assert(availableBeds >= 0, 'Beds can never be negative');

  final String id;
  final SharingType? sharing;
  final int? rentPaise;
  final int? depositPaise;
  final int availableBeds;
  final bool attachedWashroom;
  final bool ac;
  final bool balcony;
  final bool studyTable;

  bool get isComplete => sharing != null && rentPaise != null && depositPaise != null;
  bool get hasFreeBed => availableBeds > 0;

  RoomOption copyWith({
    Opt<SharingType>? sharing,
    Opt<int>? rentPaise,
    Opt<int>? depositPaise,
    int? availableBeds,
    bool? attachedWashroom,
    bool? ac,
    bool? balcony,
    bool? studyTable,
  }) => RoomOption(
    id: id,
    sharing: _pick(sharing, this.sharing),
    rentPaise: _pick(rentPaise, this.rentPaise),
    depositPaise: _pick(depositPaise, this.depositPaise),
    availableBeds: availableBeds ?? this.availableBeds,
    attachedWashroom: attachedWashroom ?? this.attachedWashroom,
    ac: ac ?? this.ac,
    balcony: balcony ?? this.balcony,
    studyTable: studyTable ?? this.studyTable,
  );
}

/// A nearby place, shown 'as stated by the publisher' (section 5.1).
@immutable
class NearbyPlace {
  const NearbyPlace({required this.name, required this.category, required this.band, this.placeId});

  final String name;
  final NearbyCategory category;
  final DistanceBand band;

  /// Set when the place was picked from the BricksMela place list; a typed
  /// place has none and is sent to staff to add to the list (LIST-10).
  final String? placeId;
}

/// One listing photo: WebP of at most 100 KB, labelled by room or by room
/// option (BR-24). [url] is a CDN or short-lived signed URL; [blurHash] is
/// the placeholder shown in the photo's own colours until it has loaded.
@immutable
class ListingPhoto {
  const ListingPhoto({
    required this.id,
    required this.label,
    this.url,
    this.thumbUrl,
    this.blurHash,
    this.roomOptionId,
    this.bytes = 0,
    this.isCover = false,
  });

  final String id;
  final PhotoLabel label;
  final String? url;

  /// The 400 px thumbnail, shown while the full photo loads.
  final String? thumbUrl;
  final String? blurHash;
  final String? roomOptionId;
  final int bytes;
  final bool isCover;

  ListingPhoto copyWith({PhotoLabel? label, bool? isCover, Opt<String>? roomOptionId}) => ListingPhoto(
    id: id,
    label: label ?? this.label,
    url: url,
    blurHash: blurHash,
    roomOptionId: _pick(roomOptionId, this.roomOptionId),
    bytes: bytes,
    isCover: isCover ?? this.isCover,
  );
}

/// Everything a publisher states about a property: the 14 form sections as
/// typed fields, never free text for anything that is shown, compared or
/// filtered (section 5.1).
@immutable
class ListingContent {
  const ListingContent({
    this.category,
    this.name = '',
    this.address = const ListingAddress(),
    this.keyword = '',
    this.aliases = const [],
    this.nearby = const [],
    this.photos = const [],
    this.specs = const RoomSpecs(),
    this.roomOptions = const [],
    this.furnishing,
    this.furnishingItems = const {},
    this.amenities = const {},
    this.food = const FoodInfo(),
    this.rent = const RentInfo(),
    this.rules = const HouseRules(),
    this.gate = const GateTimings(),
    this.terms = const RentalTerms(),
    this.description = '',
  });

  final PropertyCategory? category;
  final String name;
  final ListingAddress address;

  /// Top location keyword plus 1 to 5 search aliases (BR-32).
  final String keyword;
  final List<String> aliases;
  final List<NearbyPlace> nearby;
  final List<ListingPhoto> photos;
  final RoomSpecs specs;
  final List<RoomOption> roomOptions;
  final Furnishing? furnishing;
  final Set<String> furnishingItems;
  final Set<String> amenities;
  final FoodInfo food;
  final RentInfo rent;
  final HouseRules rules;
  final GateTimings gate;
  final RentalTerms terms;
  final String description;

  bool get hasRoomOptions => category?.hasRoomOptions ?? false;

  ListingPhoto? get cover {
    if (photos.isEmpty) return null;
    return photos.firstWhere((p) => p.isCover, orElse: () => photos.first);
  }

  /// Lowest rent among room options with a free bed ('From 6,000 / month');
  /// the plain monthly rent for every other category.
  int? get displayRentPaise {
    if (!hasRoomOptions) return rent.rentPaise;
    final rents = roomOptions.where((o) => o.hasFreeBed && o.rentPaise != null).map((o) => o.rentPaise!);
    return rents.isEmpty ? null : rents.reduce((a, b) => a < b ? a : b);
  }

  ListingContent copyWith({
    Opt<PropertyCategory>? category,
    String? name,
    ListingAddress? address,
    String? keyword,
    List<String>? aliases,
    List<NearbyPlace>? nearby,
    List<ListingPhoto>? photos,
    RoomSpecs? specs,
    List<RoomOption>? roomOptions,
    Opt<Furnishing>? furnishing,
    Set<String>? furnishingItems,
    Set<String>? amenities,
    FoodInfo? food,
    RentInfo? rent,
    HouseRules? rules,
    GateTimings? gate,
    RentalTerms? terms,
    String? description,
  }) => ListingContent(
    category: _pick(category, this.category),
    name: name ?? this.name,
    address: address ?? this.address,
    keyword: keyword ?? this.keyword,
    aliases: aliases ?? this.aliases,
    nearby: nearby ?? this.nearby,
    photos: photos ?? this.photos,
    specs: specs ?? this.specs,
    roomOptions: roomOptions ?? this.roomOptions,
    furnishing: _pick(furnishing, this.furnishing),
    furnishingItems: furnishingItems ?? this.furnishingItems,
    amenities: amenities ?? this.amenities,
    food: food ?? this.food,
    rent: rent ?? this.rent,
    rules: rules ?? this.rules,
    gate: gate ?? this.gate,
    terms: terms ?? this.terms,
    description: description ?? this.description,
  );
}
