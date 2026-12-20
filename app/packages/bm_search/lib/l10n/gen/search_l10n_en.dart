// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'search_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SearchL10nEn extends SearchL10n {
  SearchL10nEn([String locale = 'en']) : super(locale);

  @override
  String get homeGreeting => 'Find a home you will love';

  @override
  String homeGreetingName(Object name) {
    return 'Hello $name, find a home you will love';
  }

  @override
  String get searchHint => 'Locality, city or PIN';

  @override
  String get searchBoxLabel => 'Search for a place';

  @override
  String get voiceSearch => 'Search by voice';

  @override
  String get voiceListening => 'Listening… say something like “PG near Salt Lake under 8000”';

  @override
  String get voiceUnavailable => 'Voice search is not available on this device.';

  @override
  String get voiceNotUnderstood => 'We couldn\'t find a place in that. Please try again or type it.';

  @override
  String get nearMe => 'Near me';

  @override
  String get nearMeDenied => 'Location permission is off. You can still search by place.';

  @override
  String get nearMeUnavailable => 'We couldn\'t get your location. Search by place instead.';

  @override
  String get quickFilters => 'Quick filters';

  @override
  String get recentSearches => 'Recent searches';

  @override
  String get clearRecent => 'Clear';

  @override
  String get popularLocalities => 'Popular localities';

  @override
  String get recentlyViewed => 'Recently viewed';

  @override
  String get featuredHomes => 'Featured';

  @override
  String get browseAll => 'Browse all homes';

  @override
  String noSuggestions(Object query) {
    return 'No place matches “$query”. Check the spelling or try a PIN code.';
  }

  @override
  String get typeToSearch =>
      'Type a locality, city, landmark or PIN code. You can also describe the home: “2 BHK in Salt Lake under 15k”.';

  @override
  String showingFor(Object name) {
    return 'Showing places for “$name”';
  }

  @override
  String typedFilters(Object filters) {
    return 'Also applied: $filters';
  }

  @override
  String typedInArea(Object area) {
    return 'Search in $area';
  }

  @override
  String get typedChooseArea => 'Choose where to search';

  @override
  String get resultsAll => 'All homes';

  @override
  String get resultsNearMe => 'Homes near you';

  @override
  String resultCount(int count, Object formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted homes',
      one: '1 home',
      zero: 'No homes',
    );
    return '$_temp0';
  }

  @override
  String get resultCountCapped => '1,000+ homes';

  @override
  String typicalRent(Object low, Object high) {
    return 'Typical rent here: $low - $high';
  }

  @override
  String get filters => 'Filters';

  @override
  String filtersCount(Object count) {
    return 'Filters ($count)';
  }

  @override
  String get sort => 'Sort';

  @override
  String get sortTitle => 'Sort by';

  @override
  String get bestMatchInfo =>
      'Best Match balances how well a home matches your search, distance, your budget, freshness and listing quality. Featured homes are never mixed in.';

  @override
  String get sortNeedsPlace => 'Choose a place or Near me to sort by distance.';

  @override
  String withinKm(Object km) {
    return 'Within $km km';
  }

  @override
  String get viewCards => 'Show large photo cards';

  @override
  String get viewList => 'Show compact list';

  @override
  String get saveSearch => 'Save search and alert me';

  @override
  String get searchSaved => 'Search saved. We will alert you when a matching home goes live.';

  @override
  String get savedLimit => 'You can keep up to 10 saved searches. Delete one to save another.';

  @override
  String get signInToSave => 'Sign in as a tenant to save searches and get alerts.';

  @override
  String get fewResultsTitle => 'Looking for more?';

  @override
  String moreWithinKm(Object km) {
    return 'More within $km km';
  }

  @override
  String get nearbyLocalities => 'Nearby localities';

  @override
  String get emptyTitle => 'No homes match yet';

  @override
  String get emptyBody => 'Try a wider area or fewer filters, or save this search and we will alert you.';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get endOfResults => 'You have seen all the homes for this search.';

  @override
  String showHomes(Object count) {
    return 'Show $count homes';
  }

  @override
  String get showHomesCapped => 'Show 1,000+ homes';

  @override
  String get reset => 'Reset';

  @override
  String get filterCategory => 'Category';

  @override
  String get filterRent => 'Monthly rent';

  @override
  String get rentAny => 'Any rent';

  @override
  String rentRange(Object low, Object high) {
    return '$low to $high';
  }

  @override
  String rentUpTo(Object high) {
    return 'Up to $high';
  }

  @override
  String rentFrom(Object low) {
    return 'From $low';
  }

  @override
  String get filterBhk => 'BHK';

  @override
  String get filterSharing => 'Sharing type';

  @override
  String get filterFurnishing => 'Furnishing';

  @override
  String get filterWho => 'Who can stay';

  @override
  String get filterGender => 'PG / hostel / roommate for';

  @override
  String get filterPublisher => 'Listed by';

  @override
  String get filterFood => 'Food and amenities';

  @override
  String get filterMeals => 'Meals';

  @override
  String get filterDiet => 'Diet';

  @override
  String get filterTrust => 'Trust';

  @override
  String get filterCosts => 'Costs';

  @override
  String get filterMaxDeposit => 'Maximum deposit';

  @override
  String get filterMaxMoveIn => 'Maximum move-in cost';

  @override
  String get anyAmount => 'Any';

  @override
  String upTo(Object amount) {
    return 'Up to $amount';
  }

  @override
  String get filterRules => 'Rules and access';

  @override
  String get filterFacilities => 'Facilities';

  @override
  String get filterNearby => 'Nearby';

  @override
  String get savedSearchesTitle => 'Saved searches';

  @override
  String get savedEmptyTitle => 'No saved searches';

  @override
  String get savedEmptyBody => 'Save a search from the results screen to be alerted when a matching home goes live.';

  @override
  String savedOn(Object date) {
    return 'Saved on $date';
  }

  @override
  String get deleteSaved => 'Delete saved search';

  @override
  String filtersApplied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters',
      one: '1 filter',
      zero: 'No filters',
    );
    return '$_temp0';
  }

  @override
  String get filterArea => 'Built-up area';

  @override
  String get areaAny => 'Any size';

  @override
  String areaFrom(Object min) {
    return '$min+ sq ft';
  }

  @override
  String areaUpTo(Object max) {
    return 'Up to $max sq ft';
  }

  @override
  String areaRange(Object min, Object max) {
    return '$min to $max sq ft';
  }

  @override
  String get filterMoveInBy => 'Move in by';

  @override
  String moveInWithin(String when) {
    String _temp0 = intl.Intl.selectLogic(when, {
      'now': 'Now',
      'twoWeeks': 'In 2 weeks',
      'oneMonth': 'In a month',
      'threeMonths': 'In 3 months',
      'other': 'Later',
    });
    return '$_temp0';
  }

  @override
  String browseAllIn(Object area) {
    return 'Browse all homes in $area';
  }

  @override
  String get areaTitle => 'Where are you looking?';

  @override
  String get areaSubtitle =>
      'Choose a prime city or your state. A search without a locality or PIN code shows homes there. You can change it any time.';

  @override
  String get areaFilterHint => 'Search a city or state';

  @override
  String get areaPrimeCities => 'Prime cities';

  @override
  String get areaAllStates => 'All states and union territories';

  @override
  String areaNoMatch(Object query) {
    return 'No city or state matches “$query”.';
  }

  @override
  String areaSearchingIn(Object area) {
    return 'Searching in $area';
  }

  @override
  String get areaChoose => 'Choose your city or state';

  @override
  String get areaChange => 'Change area';

  @override
  String get areaSelected => 'Selected';

  @override
  String get areaClose => 'Close';

  @override
  String get areaLoadFailedTitle => 'Could not load places';

  @override
  String get areaLoadFailed => 'Check your connection and try again.';

  @override
  String get areaRetry => 'Try again';
}
