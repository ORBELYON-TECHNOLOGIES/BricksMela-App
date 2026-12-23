import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'core_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of CoreL10n
/// returned by `CoreL10n.of(context)`.
///
/// Applications need to include `CoreL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/core_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: CoreL10n.localizationsDelegates,
///   supportedLocales: CoreL10n.supportedLocales,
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
/// be consistent with the languages listed in the CoreL10n.supportedLocales
/// property.
abstract class CoreL10n {
  CoreL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static CoreL10n of(BuildContext context) {
    return Localizations.of<CoreL10n>(context, CoreL10n)!;
  }

  static const LocalizationsDelegate<CoreL10n> delegate = _CoreL10nDelegate();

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

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'BricksMela'**
  String get appName;

  /// No description provided for @poweredBy.
  ///
  /// In en, this message translates to:
  /// **'Powered by ORBELYON TECHNOLOGIES'**
  String get poweredBy;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionRetry;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get actionSubmit;

  /// No description provided for @actionReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get actionReport;

  /// No description provided for @actionSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get actionSignIn;

  /// No description provided for @actionSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get actionSignUp;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'(optional)'**
  String get optional;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @notStated.
  ///
  /// In en, this message translates to:
  /// **'Not stated'**
  String get notStated;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show or hide password'**
  String get showPassword;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increase;

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decrease;

  /// No description provided for @errTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errTitle;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach BricksMela. Check your connection and try again.'**
  String get errNetwork;

  /// No description provided for @errServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Please try again in a moment.'**
  String get errServer;

  /// No description provided for @errRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment and try again.'**
  String get errRateLimited;

  /// No description provided for @errRateLimitedSeconds.
  ///
  /// In en, this message translates to:
  /// **'Please wait {seconds} seconds and try again.'**
  String errRateLimitedSeconds(Object seconds);

  /// No description provided for @errUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'The email, password or code is not correct.'**
  String get errUnauthorized;

  /// No description provided for @errSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'You have been signed out. Please sign in again.'**
  String get errSessionExpired;

  /// No description provided for @errForbidden.
  ///
  /// In en, this message translates to:
  /// **'This action is not available for your account.'**
  String get errForbidden;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that. It may no longer be available.'**
  String get errNotFound;

  /// No description provided for @errValidation.
  ///
  /// In en, this message translates to:
  /// **'Please correct the highlighted fields.'**
  String get errValidation;

  /// No description provided for @errInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired. Check it and try again.'**
  String get errInvalidCode;

  /// No description provided for @errPlanRequired.
  ///
  /// In en, this message translates to:
  /// **'You need an active plan to do this.'**
  String get errPlanRequired;

  /// No description provided for @errNumberNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Verify your WhatsApp number first.'**
  String get errNumberNotVerified;

  /// No description provided for @errFairUse.
  ///
  /// In en, this message translates to:
  /// **'You have reached today\'s fair-use limit. It resets at midnight IST.'**
  String get errFairUse;

  /// No description provided for @errAlreadyTagged.
  ///
  /// In en, this message translates to:
  /// **'You have already tagged this property.'**
  String get errAlreadyTagged;

  /// No description provided for @errNameMismatch.
  ///
  /// In en, this message translates to:
  /// **'The name you typed does not match the name on your account.'**
  String get errNameMismatch;

  /// No description provided for @errSuspended.
  ///
  /// In en, this message translates to:
  /// **'Your account is suspended. Open Help to see the reason or to appeal.'**
  String get errSuspended;

  /// No description provided for @errIntegrity.
  ///
  /// In en, this message translates to:
  /// **'This action is not available on this device. You can still browse listings.'**
  String get errIntegrity;

  /// No description provided for @errPromo.
  ///
  /// In en, this message translates to:
  /// **'This promo code is not valid for this purchase.'**
  String get errPromo;

  /// No description provided for @errEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account already exists for this email. Sign in instead.'**
  String get errEmailInUse;

  /// No description provided for @errWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password of 8 to 64 characters.'**
  String get errWeakPassword;

  /// No description provided for @errDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'You have reached today\'s limit. Please try again tomorrow.'**
  String get errDailyLimit;

  /// No description provided for @errConflict.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be done right now. Refresh and try again.'**
  String get errConflict;

  /// No description provided for @errSentDifferently.
  ///
  /// In en, this message translates to:
  /// **'This request was already sent with different details. Please start it again.'**
  String get errSentDifferently;

  /// No description provided for @offlineTitle.
  ///
  /// In en, this message translates to:
  /// **'You are offline'**
  String get offlineTitle;

  /// No description provided for @amountPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{amount} / month'**
  String amountPerMonth(Object amount);

  /// No description provided for @amountFromPerMonth.
  ///
  /// In en, this message translates to:
  /// **'From {amount} / month'**
  String amountFromPerMonth(Object amount);

  /// No description provided for @rentOnRequest.
  ///
  /// In en, this message translates to:
  /// **'Rent not stated'**
  String get rentOnRequest;

  /// No description provided for @ratingSummary.
  ///
  /// In en, this message translates to:
  /// **'{rating} ({count})'**
  String ratingSummary(Object rating, Object count);

  /// No description provided for @ratingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Rated {rating} out of 5 from {count} reviews'**
  String ratingSemantics(Object rating, Object count);

  /// No description provided for @noReviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get noReviewsYet;

  /// No description provided for @morePhotos.
  ///
  /// In en, this message translates to:
  /// **'+{count} photos'**
  String morePhotos(Object count);

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String timeMinutesAgo(Object count);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String timeHoursAgo(Object count);

  /// No description provided for @timeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String timeDaysAgo(int count);

  /// No description provided for @availableNow.
  ///
  /// In en, this message translates to:
  /// **'Available now'**
  String get availableNow;

  /// No description provided for @availableFrom.
  ///
  /// In en, this message translates to:
  /// **'Available from {date}'**
  String availableFrom(Object date);

  /// No description provided for @hours24.
  ///
  /// In en, this message translates to:
  /// **'24 hours'**
  String get hours24;

  /// No description provided for @daysCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String daysCount(int count);

  /// No description provided for @monthsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month} other{{count} months}}'**
  String monthsCount(int count);

  /// No description provided for @roleLabel.
  ///
  /// In en, this message translates to:
  /// **'{role, select, owner{Owner} broker{Broker} tenant{Tenant} other{Member}}'**
  String roleLabel(String role);

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'{category, select, house{House} villa{Villa} flat{Flat / Apartment} pg{PG} hostel{Hostel} roommate{Room / Roommate} other{Property}}'**
  String categoryLabel(String category);

  /// No description provided for @listingStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'{status, select, draft{Draft} pendingReview{Pending review} changesRequested{Changes requested} live{Live} liveNotConfirmed{Live - not confirmed recently} pausedNotConfirmed{Paused - not confirmed} pausedPlanExpired{Paused - plan expired} pausedByPublisher{Paused by you} full{Full} rented{Rented} suspended{Suspended} rejected{Rejected} deleted{Deleted} other{Unknown}}'**
  String listingStatusLabel(String status);

  /// No description provided for @bhkLabel.
  ///
  /// In en, this message translates to:
  /// **'{bhk, select, rk1{1 RK} bhk1{1 BHK} bhk2{2 BHK} bhk3{3 BHK} bhk4{4 BHK} bhk5{5 BHK} privateRoom{Private room} sharedRoom{Shared room} other{Room}}'**
  String bhkLabel(String bhk);

  /// No description provided for @sharingLabel.
  ///
  /// In en, this message translates to:
  /// **'{sharing, select, single{Single} twoSharing{Double sharing} threeSharing{Triple sharing} fourPlus{4 or more sharing} other{Sharing}}'**
  String sharingLabel(String sharing);

  /// No description provided for @furnishingLabel.
  ///
  /// In en, this message translates to:
  /// **'{level, select, furnished{Furnished} semiFurnished{Semi-furnished} unfurnished{Unfurnished} other{Not stated}}'**
  String furnishingLabel(String level);

  /// No description provided for @foodLabel.
  ///
  /// In en, this message translates to:
  /// **'{food, select, included{Food included in rent} extraCost{Food at extra cost} notAvailable{Food not available} other{Not stated}}'**
  String foodLabel(String food);

  /// No description provided for @mealLabel.
  ///
  /// In en, this message translates to:
  /// **'{meal, select, breakfast{Breakfast} lunch{Lunch} dinner{Dinner} other{Meal}}'**
  String mealLabel(String meal);

  /// No description provided for @dietLabel.
  ///
  /// In en, this message translates to:
  /// **'{diet, select, veg{Veg} nonVeg{Non-veg} both{Veg and non-veg} other{Not stated}}'**
  String dietLabel(String diet);

  /// No description provided for @preferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'{preference, select, family{Family} bachelorMen{Bachelor men} bachelorWomen{Bachelor women} students{Students} workingProfessionals{Working professionals} couples{Couples} other{Anyone}}'**
  String preferenceLabel(String preference);

  /// No description provided for @genderLabel.
  ///
  /// In en, this message translates to:
  /// **'{gender, select, male{Men} female{Women} any{Any gender} other{Not stated}}'**
  String genderLabel(String gender);

  /// No description provided for @nearbyLabel.
  ///
  /// In en, this message translates to:
  /// **'{category, select, metro{Metro} railway{Railway station} busStop{Bus stop} landmark{Landmark} market{Market} hospital{Hospital} school{School / College} office{Office area} other{Other}}'**
  String nearbyLabel(String category);

  /// No description provided for @bandLabel.
  ///
  /// In en, this message translates to:
  /// **'{band, select, under500m{Under 500 m} km05to1{0.5 - 1 km} km1to2{1 - 2 km} km2to5{2 - 5 km} km5plus{5 km+} other{Nearby}}'**
  String bandLabel(String band);

  /// No description provided for @photoLabel.
  ///
  /// In en, this message translates to:
  /// **'{label, select, mainRoom{Main room} livingRoom{Living room} diningRoom{Dining room} bedroom1{Bedroom 1} bedroom2{Bedroom 2} bedroom3{Bedroom 3} bedroom4{Bedroom 4} bedroom5{Bedroom 5} kitchen{Kitchen} washroom{Washroom} balcony{Balcony} exterior{Exterior} entrance{Entrance} parking{Parking} commonArea{Common area} amenities{Amenities} other{Photo}}'**
  String photoLabel(String label);

  /// No description provided for @leadStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'{status, select, fresh{New} contacted{Contacted} visitScheduled{Visit scheduled} negotiation{Negotiation} converted{Converted} closed{Closed} other{Unknown}}'**
  String leadStatusLabel(String status);

  /// No description provided for @sortLabel.
  ///
  /// In en, this message translates to:
  /// **'{sort, select, bestMatch{Best Match} nearest{Nearest first} farthest{Farthest first} rentLowToHigh{Rent: Low to High} rentHighToLow{Rent: High to Low} newest{Newest first} oldest{Oldest first} recentlyUpdated{Recently updated} depositLow{Lowest security deposit} depositHigh{Highest security deposit} rentPerSqftLow{Lowest rent per sq. ft.} rentPerSqftHigh{Highest rent per sq. ft.} areaLargest{Largest area first} areaSmallest{Smallest area first} availableSoonest{Available soonest} highestRated{Highest rated} mostReviewed{Most reviewed} mostComplete{Most photos / most complete} other{Sort}}'**
  String sortLabel(String sort);

  /// No description provided for @flagLabel.
  ///
  /// In en, this message translates to:
  /// **'{flag, select, foodIncluded{Food included} foodAvailable{Food available} rating4Plus{Rated 4+ stars} recentlyConfirmed{Recently confirmed} electricityIncluded{Electricity included} maintenanceIncluded{Maintenance included} noBrokerage{No brokerage} couplesAllowed{Unmarried couples allowed} visitorsAllowed{Visitors allowed} petsAllowed{Pets allowed} nonVegAllowed{Non-veg allowed} smokingAllowed{Smoking allowed} access24h{24-hour access} ownerNotOnPremises{Owner not on premises} attachedWashroom{Attached washroom} bikeParking{Bike parking} carParking{Car parking} lift{Lift} powerBackup{Power backup} gasPipeline{Gas pipeline} wifi{Wi-Fi} gated{Gated / security} ac{AC} nearMetro{Metro nearby} nearRailway{Railway station nearby} nearBusStop{Bus stop nearby} other{Filter}}'**
  String flagLabel(String flag);

  /// No description provided for @reportReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, fake{Fake listing} rented{Already rented / not available} wrongDetails{Wrong details} wrongLocation{Wrong location} duplicate{Duplicate} offensive{Offensive content} brokerNotDisclosed{Broker not disclosed} discriminatoryRule{Discriminatory rule} other{Something else}}'**
  String reportReasonLabel(String reason);

  /// No description provided for @ticketStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'{status, select, open{Open} inProgress{In progress} waitingForUser{Waiting for you} resolved{Resolved} closed{Closed} other{Unknown}}'**
  String ticketStatusLabel(String status);

  /// No description provided for @moveInItemLabel.
  ///
  /// In en, this message translates to:
  /// **'{item, select, deposit{Security deposit} advanceRent{Advance rent} firstMonthRent{First month\'s rent} brokerage{Brokerage} oneTimeCharges{One-time charges} other{Charge}}'**
  String moveInItemLabel(String item);

  /// No description provided for @notificationTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'{type, select, leads{New leads} listingStatus{Listing updates} plan{Plan reminders} availability{Availability reminders} reviews{New reviews} savedSearch{Saved-search alerts} support{Support replies} refunds{Refund status} other{Notifications}}'**
  String notificationTypeLabel(String type);

  /// No description provided for @placeKindLabel.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, pincode{PIN code} locality{Locality} city{City} landmark{Landmark} area{Area} district{District} state{State} other{Place}}'**
  String placeKindLabel(String kind);

  /// No description provided for @licencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get licencesTitle;

  /// No description provided for @licencesIntro.
  ///
  /// In en, this message translates to:
  /// **'BricksMela is built with the free software and fonts listed here. Choose one to read its licence.'**
  String get licencesIntro;

  /// No description provided for @licencesDataCredit.
  ///
  /// In en, this message translates to:
  /// **'PIN code data: Department of Posts, Government of India, from the Open Government Data Platform India (data.gov.in), under the Government Open Data Licence - India.'**
  String get licencesDataCredit;

  /// No description provided for @licenceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 licence} other{{count} licences}}'**
  String licenceCount(int count);
}

class _CoreL10nDelegate extends LocalizationsDelegate<CoreL10n> {
  const _CoreL10nDelegate();

  @override
  Future<CoreL10n> load(Locale locale) {
    return SynchronousFuture<CoreL10n>(lookupCoreL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_CoreL10nDelegate old) => false;
}

CoreL10n lookupCoreL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return CoreL10nEn();
  }

  throw FlutterError(
    'CoreL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
