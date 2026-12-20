import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'search_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of SearchL10n
/// returned by `SearchL10n.of(context)`.
///
/// Applications need to include `SearchL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/search_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: SearchL10n.localizationsDelegates,
///   supportedLocales: SearchL10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the SearchL10n.supportedLocales
/// property.
abstract class SearchL10n {
  SearchL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static SearchL10n of(BuildContext context) {
    return Localizations.of<SearchL10n>(context, SearchL10n)!;
  }

  static const LocalizationsDelegate<SearchL10n> delegate = _SearchL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Find a home you will love'**
  String get homeGreeting;

  /// No description provided for @homeGreetingName.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}, find a home you will love'**
  String homeGreetingName(Object name);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Locality, city or PIN'**
  String get searchHint;

  /// No description provided for @searchBoxLabel.
  ///
  /// In en, this message translates to:
  /// **'Search for a place'**
  String get searchBoxLabel;

  /// No description provided for @voiceSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by voice'**
  String get voiceSearch;

  /// No description provided for @voiceListening.
  ///
  /// In en, this message translates to:
  /// **'Listening… say something like “PG near Salt Lake under 8000”'**
  String get voiceListening;

  /// No description provided for @voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice search is not available on this device.'**
  String get voiceUnavailable;

  /// No description provided for @voiceNotUnderstood.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find a place in that. Please try again or type it.'**
  String get voiceNotUnderstood;

  /// No description provided for @nearMe.
  ///
  /// In en, this message translates to:
  /// **'Near me'**
  String get nearMe;

  /// No description provided for @nearMeDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is off. You can still search by place.'**
  String get nearMeDenied;

  /// No description provided for @nearMeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t get your location. Search by place instead.'**
  String get nearMeUnavailable;

  /// No description provided for @quickFilters.
  ///
  /// In en, this message translates to:
  /// **'Quick filters'**
  String get quickFilters;

  /// No description provided for @recentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get recentSearches;

  /// No description provided for @clearRecent.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearRecent;

  /// No description provided for @popularLocalities.
  ///
  /// In en, this message translates to:
  /// **'Popular localities'**
  String get popularLocalities;

  /// No description provided for @recentlyViewed.
  ///
  /// In en, this message translates to:
  /// **'Recently viewed'**
  String get recentlyViewed;

  /// No description provided for @featuredHomes.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get featuredHomes;

  /// No description provided for @browseAll.
  ///
  /// In en, this message translates to:
  /// **'Browse all homes'**
  String get browseAll;

  /// No description provided for @noSuggestions.
  ///
  /// In en, this message translates to:
  /// **'No place matches “{query}”. Check the spelling or try a PIN code.'**
  String noSuggestions(Object query);

  /// No description provided for @typeToSearch.
  ///
  /// In en, this message translates to:
  /// **'Type a locality, city, landmark or PIN code. You can also describe the home: “2 BHK in Salt Lake under 15k”.'**
  String get typeToSearch;

  /// No description provided for @showingFor.
  ///
  /// In en, this message translates to:
  /// **'Showing places for “{name}”'**
  String showingFor(Object name);

  /// No description provided for @typedFilters.
  ///
  /// In en, this message translates to:
  /// **'Also applied: {filters}'**
  String typedFilters(Object filters);

  /// No description provided for @typedInArea.
  ///
  /// In en, this message translates to:
  /// **'Search in {area}'**
  String typedInArea(Object area);

  /// No description provided for @typedChooseArea.
  ///
  /// In en, this message translates to:
  /// **'Choose where to search'**
  String get typedChooseArea;

  /// No description provided for @resultsAll.
  ///
  /// In en, this message translates to:
  /// **'All homes'**
  String get resultsAll;

  /// No description provided for @resultsNearMe.
  ///
  /// In en, this message translates to:
  /// **'Homes near you'**
  String get resultsNearMe;

  /// No description provided for @resultCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No homes} =1{1 home} other{{formatted} homes}}'**
  String resultCount(int count, Object formatted);

  /// No description provided for @resultCountCapped.
  ///
  /// In en, this message translates to:
  /// **'1,000+ homes'**
  String get resultCountCapped;

  /// No description provided for @typicalRent.
  ///
  /// In en, this message translates to:
  /// **'Typical rent here: {low} - {high}'**
  String typicalRent(Object low, Object high);

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @filtersCount.
  ///
  /// In en, this message translates to:
  /// **'Filters ({count})'**
  String filtersCount(Object count);

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @sortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortTitle;

  /// No description provided for @bestMatchInfo.
  ///
  /// In en, this message translates to:
  /// **'Best Match balances how well a home matches your search, distance, your budget, freshness and listing quality. Featured homes are never mixed in.'**
  String get bestMatchInfo;

  /// No description provided for @sortNeedsPlace.
  ///
  /// In en, this message translates to:
  /// **'Choose a place or Near me to sort by distance.'**
  String get sortNeedsPlace;

  /// No description provided for @withinKm.
  ///
  /// In en, this message translates to:
  /// **'Within {km} km'**
  String withinKm(Object km);

  /// No description provided for @viewCards.
  ///
  /// In en, this message translates to:
  /// **'Show large photo cards'**
  String get viewCards;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'Show compact list'**
  String get viewList;

  /// No description provided for @saveSearch.
  ///
  /// In en, this message translates to:
  /// **'Save search and alert me'**
  String get saveSearch;

  /// No description provided for @searchSaved.
  ///
  /// In en, this message translates to:
  /// **'Search saved. We will alert you when a matching home goes live.'**
  String get searchSaved;

  /// No description provided for @savedLimit.
  ///
  /// In en, this message translates to:
  /// **'You can keep up to 10 saved searches. Delete one to save another.'**
  String get savedLimit;

  /// No description provided for @signInToSave.
  ///
  /// In en, this message translates to:
  /// **'Sign in as a tenant to save searches and get alerts.'**
  String get signInToSave;

  /// No description provided for @fewResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Looking for more?'**
  String get fewResultsTitle;

  /// No description provided for @moreWithinKm.
  ///
  /// In en, this message translates to:
  /// **'More within {km} km'**
  String moreWithinKm(Object km);

  /// No description provided for @nearbyLocalities.
  ///
  /// In en, this message translates to:
  /// **'Nearby localities'**
  String get nearbyLocalities;

  /// No description provided for @emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No homes match yet'**
  String get emptyTitle;

  /// No description provided for @emptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try a wider area or fewer filters, or save this search and we will alert you.'**
  String get emptyBody;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @endOfResults.
  ///
  /// In en, this message translates to:
  /// **'You have seen all the homes for this search.'**
  String get endOfResults;

  /// No description provided for @showHomes.
  ///
  /// In en, this message translates to:
  /// **'Show {count} homes'**
  String showHomes(Object count);

  /// No description provided for @showHomesCapped.
  ///
  /// In en, this message translates to:
  /// **'Show 1,000+ homes'**
  String get showHomesCapped;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @filterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get filterCategory;

  /// No description provided for @filterRent.
  ///
  /// In en, this message translates to:
  /// **'Monthly rent'**
  String get filterRent;

  /// No description provided for @rentAny.
  ///
  /// In en, this message translates to:
  /// **'Any rent'**
  String get rentAny;

  /// No description provided for @rentRange.
  ///
  /// In en, this message translates to:
  /// **'{low} to {high}'**
  String rentRange(Object low, Object high);

  /// No description provided for @rentUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {high}'**
  String rentUpTo(Object high);

  /// No description provided for @rentFrom.
  ///
  /// In en, this message translates to:
  /// **'From {low}'**
  String rentFrom(Object low);

  /// No description provided for @filterBhk.
  ///
  /// In en, this message translates to:
  /// **'BHK'**
  String get filterBhk;

  /// No description provided for @filterSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing type'**
  String get filterSharing;

  /// No description provided for @filterFurnishing.
  ///
  /// In en, this message translates to:
  /// **'Furnishing'**
  String get filterFurnishing;

  /// No description provided for @filterWho.
  ///
  /// In en, this message translates to:
  /// **'Who can stay'**
  String get filterWho;

  /// No description provided for @filterGender.
  ///
  /// In en, this message translates to:
  /// **'PG / hostel / roommate for'**
  String get filterGender;

  /// No description provided for @filterPublisher.
  ///
  /// In en, this message translates to:
  /// **'Listed by'**
  String get filterPublisher;

  /// No description provided for @filterFood.
  ///
  /// In en, this message translates to:
  /// **'Food and amenities'**
  String get filterFood;

  /// No description provided for @filterMeals.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get filterMeals;

  /// No description provided for @filterDiet.
  ///
  /// In en, this message translates to:
  /// **'Diet'**
  String get filterDiet;

  /// No description provided for @filterTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get filterTrust;

  /// No description provided for @filterCosts.
  ///
  /// In en, this message translates to:
  /// **'Costs'**
  String get filterCosts;

  /// No description provided for @filterMaxDeposit.
  ///
  /// In en, this message translates to:
  /// **'Maximum deposit'**
  String get filterMaxDeposit;

  /// No description provided for @filterMaxMoveIn.
  ///
  /// In en, this message translates to:
  /// **'Maximum move-in cost'**
  String get filterMaxMoveIn;

  /// No description provided for @anyAmount.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get anyAmount;

  /// No description provided for @upTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {amount}'**
  String upTo(Object amount);

  /// No description provided for @filterRules.
  ///
  /// In en, this message translates to:
  /// **'Rules and access'**
  String get filterRules;

  /// No description provided for @filterFacilities.
  ///
  /// In en, this message translates to:
  /// **'Facilities'**
  String get filterFacilities;

  /// No description provided for @filterNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get filterNearby;

  /// No description provided for @savedSearchesTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved searches'**
  String get savedSearchesTitle;

  /// No description provided for @savedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved searches'**
  String get savedEmptyTitle;

  /// No description provided for @savedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Save a search from the results screen to be alerted when a matching home goes live.'**
  String get savedEmptyBody;

  /// No description provided for @savedOn.
  ///
  /// In en, this message translates to:
  /// **'Saved on {date}'**
  String savedOn(Object date);

  /// No description provided for @deleteSaved.
  ///
  /// In en, this message translates to:
  /// **'Delete saved search'**
  String get deleteSaved;

  /// No description provided for @filtersApplied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No filters} =1{1 filter} other{{count} filters}}'**
  String filtersApplied(int count);

  /// No description provided for @filterArea.
  ///
  /// In en, this message translates to:
  /// **'Built-up area'**
  String get filterArea;

  /// No description provided for @areaAny.
  ///
  /// In en, this message translates to:
  /// **'Any size'**
  String get areaAny;

  /// No description provided for @areaFrom.
  ///
  /// In en, this message translates to:
  /// **'{min}+ sq ft'**
  String areaFrom(Object min);

  /// No description provided for @areaUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {max} sq ft'**
  String areaUpTo(Object max);

  /// No description provided for @areaRange.
  ///
  /// In en, this message translates to:
  /// **'{min} to {max} sq ft'**
  String areaRange(Object min, Object max);

  /// No description provided for @filterMoveInBy.
  ///
  /// In en, this message translates to:
  /// **'Move in by'**
  String get filterMoveInBy;

  /// No description provided for @moveInWithin.
  ///
  /// In en, this message translates to:
  /// **'{when, select, now{Now} twoWeeks{In 2 weeks} oneMonth{In a month} threeMonths{In 3 months} other{Later}}'**
  String moveInWithin(String when);

  /// No description provided for @browseAllIn.
  ///
  /// In en, this message translates to:
  /// **'Browse all homes in {area}'**
  String browseAllIn(Object area);

  /// No description provided for @areaTitle.
  ///
  /// In en, this message translates to:
  /// **'Where are you looking?'**
  String get areaTitle;

  /// No description provided for @areaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a prime city or your state. A search without a locality or PIN code shows homes there. You can change it any time.'**
  String get areaSubtitle;

  /// No description provided for @areaFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Search a city or state'**
  String get areaFilterHint;

  /// No description provided for @areaPrimeCities.
  ///
  /// In en, this message translates to:
  /// **'Prime cities'**
  String get areaPrimeCities;

  /// No description provided for @areaAllStates.
  ///
  /// In en, this message translates to:
  /// **'All states and union territories'**
  String get areaAllStates;

  /// No description provided for @areaNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No city or state matches “{query}”.'**
  String areaNoMatch(Object query);

  /// No description provided for @areaSearchingIn.
  ///
  /// In en, this message translates to:
  /// **'Searching in {area}'**
  String areaSearchingIn(Object area);

  /// No description provided for @areaChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose your city or state'**
  String get areaChoose;

  /// No description provided for @areaChange.
  ///
  /// In en, this message translates to:
  /// **'Change area'**
  String get areaChange;

  /// No description provided for @areaSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get areaSelected;

  /// No description provided for @areaClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get areaClose;

  /// No description provided for @areaLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load places'**
  String get areaLoadFailedTitle;

  /// No description provided for @areaLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get areaLoadFailed;

  /// No description provided for @areaRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get areaRetry;
}

class _SearchL10nDelegate extends LocalizationsDelegate<SearchL10n> {
  const _SearchL10nDelegate();

  @override
  Future<SearchL10n> load(Locale locale) {
    return SynchronousFuture<SearchL10n>(lookupSearchL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_SearchL10nDelegate old) => false;
}

SearchL10n lookupSearchL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return SearchL10nEn();
  }

  throw FlutterError(
    'SearchL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
