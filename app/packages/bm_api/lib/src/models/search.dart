import 'package:meta/meta.dart';

import 'enums.dart';
import 'listing.dart';
import 'listing_views.dart';

/// A place from BricksMela's own India location database: PIN code,
/// locality, city or landmark. No maps anywhere in the product (BR-26).
@immutable
class SearchPlace {
  const SearchPlace({
    required this.id,
    required this.name,
    required this.kind,
    required this.city,
    this.state = '',
    this.pincode,
  });

  final String id;
  final String name;
  final PlaceKind kind;
  final String city;
  final String state;
  final String? pincode;

  @override
  bool operator ==(Object other) => other is SearchPlace && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Filters of section 21.4 F. Every filter works for every user, including
/// free users; the server filters on full data and returns previews.
@immutable
class SearchFilters {
  const SearchFilters({
    this.category,
    this.rentMinPaise,
    this.rentMaxPaise,
    this.bhk = const {},
    this.sharing = const {},
    this.furnishing = const {},
    this.preferences = const {},
    this.gender,
    this.publishers = const {},
    this.meals = const {},
    this.diet,
    this.flags = const {},
    this.maxMoveInPaise,
    this.maxDepositPaise,
    this.areaMinSqft,
    this.areaMaxSqft,
    this.availableBy,
  });

  static const SearchFilters none = SearchFilters();

  final PropertyCategory? category;
  final int? rentMinPaise;
  final int? rentMaxPaise;
  final Set<BhkType> bhk;
  final Set<SharingType> sharing;
  final Set<Furnishing> furnishing;
  final Set<TenantPreference> preferences;
  final GenderPreference? gender;
  final Set<UserRole> publishers;
  final Set<MealType> meals;
  final DietType? diet;
  final Set<FilterFlag> flags;
  final int? maxMoveInPaise;
  final int? maxDepositPaise;
  final int? areaMinSqft;
  final int? areaMaxSqft;

  /// Homes available to move into on or before this date (a calendar date).
  final DateTime? availableBy;

  /// Number of filter groups in use, shown on the Filters button.
  int get activeCount =>
      (category != null ? 1 : 0) +
      (rentMinPaise != null || rentMaxPaise != null ? 1 : 0) +
      bhk.length +
      sharing.length +
      furnishing.length +
      preferences.length +
      (gender != null ? 1 : 0) +
      publishers.length +
      meals.length +
      (diet != null ? 1 : 0) +
      flags.length +
      (maxMoveInPaise != null ? 1 : 0) +
      (maxDepositPaise != null ? 1 : 0) +
      (areaMinSqft != null || areaMaxSqft != null ? 1 : 0) +
      (availableBy != null ? 1 : 0);

  bool get isEmpty => activeCount == 0;

  SearchFilters copyWith({
    Opt<PropertyCategory>? category,
    Opt<int>? rentMinPaise,
    Opt<int>? rentMaxPaise,
    Set<BhkType>? bhk,
    Set<SharingType>? sharing,
    Set<Furnishing>? furnishing,
    Set<TenantPreference>? preferences,
    Opt<GenderPreference>? gender,
    Set<UserRole>? publishers,
    Set<MealType>? meals,
    Opt<DietType>? diet,
    Set<FilterFlag>? flags,
    Opt<int>? maxMoveInPaise,
    Opt<int>? maxDepositPaise,
    Opt<int>? areaMinSqft,
    Opt<int>? areaMaxSqft,
    Opt<DateTime>? availableBy,
  }) => SearchFilters(
    category: category == null ? this.category : category.value,
    rentMinPaise: rentMinPaise == null ? this.rentMinPaise : rentMinPaise.value,
    rentMaxPaise: rentMaxPaise == null ? this.rentMaxPaise : rentMaxPaise.value,
    bhk: bhk ?? this.bhk,
    sharing: sharing ?? this.sharing,
    furnishing: furnishing ?? this.furnishing,
    preferences: preferences ?? this.preferences,
    gender: gender == null ? this.gender : gender.value,
    publishers: publishers ?? this.publishers,
    meals: meals ?? this.meals,
    diet: diet == null ? this.diet : diet.value,
    flags: flags ?? this.flags,
    maxMoveInPaise: maxMoveInPaise == null ? this.maxMoveInPaise : maxMoveInPaise.value,
    maxDepositPaise: maxDepositPaise == null ? this.maxDepositPaise : maxDepositPaise.value,
    areaMinSqft: areaMinSqft == null ? this.areaMinSqft : areaMinSqft.value,
    areaMaxSqft: areaMaxSqft == null ? this.areaMaxSqft : areaMaxSqft.value,
    availableBy: availableBy == null ? this.availableBy : availableBy.value,
  );

  /// Adds or removes one value of a multi-select filter.
  static Set<T> toggled<T>(Set<T> current, T value) =>
      current.contains(value) ? ({...current}..remove(value)) : {...current, value};
}

/// The phone's position, used only for 'Near me' and never stored by the app.
typedef GeoPoint = ({double lat, double lng});

/// A normalised search request (section 21.4 C).
@immutable
class SearchQuery {
  const SearchQuery({
    this.place,
    this.nearMe = false,
    this.radiusKm = defaultRadiusKm,
    this.filters = SearchFilters.none,
    this.sort = SearchSort.bestMatch,
  });

  static const List<int> radiiKm = [2, 5, 10, 25];
  static const int defaultRadiusKm = 5;

  final SearchPlace? place;
  final bool nearMe;
  final int radiusKm;
  final SearchFilters filters;
  final SearchSort sort;

  bool get hasPlace => place != null || nearMe;

  /// Distance sorts need a centre: Near me or a place other than a state.
  bool get canSortByDistance => nearMe || (place != null && place!.kind.hasCentre);

  /// The next wider radius to offer when there are fewer than 5 results.
  int? get nextRadiusKm {
    final i = radiiKm.indexOf(radiusKm);
    return i >= 0 && i < radiiKm.length - 1 ? radiiKm[i + 1] : null;
  }

  SearchQuery copyWith({
    Opt<SearchPlace>? place,
    bool? nearMe,
    int? radiusKm,
    SearchFilters? filters,
    SearchSort? sort,
  }) => SearchQuery(
    place: place == null ? this.place : place.value,
    nearMe: nearMe ?? this.nearMe,
    radiusKm: radiusKm ?? this.radiusKm,
    filters: filters ?? this.filters,
    sort: sort ?? this.sort,
  );
}

/// 'Typical rent here: X - Y': the middle 50% of live rents for the locality
/// and category, shown only with 5 or more live listings.
@immutable
class RentRange {
  const RentRange({required this.lowPaise, required this.highPaise});
  final int lowPaise;
  final int highPaise;
}

/// One page of results, served from a ranked snapshot so the order never
/// jumps during infinite scroll (SEARCH-06).
@immutable
class SearchPage {
  const SearchPage({
    required this.items,
    required this.total,
    this.nextCursor,
    this.typicalRent,
    this.nearbyLocalities = const [],
  });

  /// Counts are exact up to this value; the server sends countCap + 1 when
  /// there are more, shown as '1,000+' (SEARCH-07).
  static const int countCap = 1000;

  final List<ListingPreview> items;
  final int total;
  final String? nextCursor;
  final RentRange? typicalRent;
  final List<SearchPlace> nearbyLocalities;

  bool get totalIsCapped => total > countCap;
}

/// A quick filter chip under the search box, managed by the Super Admin.
@immutable
class QuickChip {
  const QuickChip({required this.id, required this.label, required this.filters});
  final String id;
  final String label;
  final SearchFilters filters;
}

@immutable
class SearchHelpers {
  const SearchHelpers({this.quickChips = const [], this.popularLocalities = const [], this.featured = const []});

  final List<QuickChip> quickChips;
  final List<SearchPlace> popularLocalities;

  /// Home 'Featured' carousel; empty while Boost is switched off.
  final List<ListingPreview> featured;
}

/// The search area picker: the popular cities, then every state and union
/// territory (GET /locations/regions).
@immutable
class SearchRegions {
  const SearchRegions({this.primeCities = const [], this.states = const []});

  final List<SearchPlace> primeCities;
  final List<SearchPlace> states;
}

/// Place and filters recognised from spoken or typed text
/// ('PG near Salt Lake under 8000').
@immutable
class ParsedQuery {
  const ParsedQuery({this.place, this.filters = SearchFilters.none});
  final SearchPlace? place;
  final SearchFilters filters;
}

/// What the words in the search box mean, as they are typed: the places
/// they name and the filters they ask for ('2 bhk flat in Salt Lake under
/// 15k').
@immutable
class SearchSuggestions {
  const SearchSuggestions({this.places = const [], this.filters, this.didYouMean});

  static const SearchSuggestions none = SearchSuggestions();

  final List<SearchPlace> places;

  /// Filters the words name; null when they name none.
  final SearchFilters? filters;

  /// The first place's name when the words were not found as typed (a
  /// typing slip, another script or an older name).
  final String? didYouMean;

  bool get isEmpty => places.isEmpty && filters == null;
}

@immutable
class SavedSearch {
  const SavedSearch({required this.id, required this.query, required this.createdAt});

  final String id;
  final SearchQuery query;
  final DateTime createdAt;
}

/// City, district, state and localities for a PIN code; they fill in
/// automatically on the listing form.
@immutable
class PincodeInfo {
  const PincodeInfo({
    required this.pincode,
    required this.city,
    required this.district,
    required this.state,
    required this.localities,
  });

  final String pincode;
  final String city;
  final String district;
  final String state;
  final List<String> localities;
}
