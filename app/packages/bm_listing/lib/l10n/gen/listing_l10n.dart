import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'listing_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of ListingL10n
/// returned by `ListingL10n.of(context)`.
///
/// Applications need to include `ListingL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/listing_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: ListingL10n.localizationsDelegates,
///   supportedLocales: ListingL10n.supportedLocales,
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
/// be consistent with the languages listed in the ListingL10n.supportedLocales
/// property.
abstract class ListingL10n {
  ListingL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static ListingL10n of(BuildContext context) {
    return Localizations.of<ListingL10n>(context, ListingL10n)!;
  }

  static const LocalizationsDelegate<ListingL10n> delegate = _ListingL10nDelegate();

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

  /// No description provided for @saveFavourite.
  ///
  /// In en, this message translates to:
  /// **'Save to favourites'**
  String get saveFavourite;

  /// No description provided for @removeFavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get removeFavourite;

  /// No description provided for @signUpToSave.
  ///
  /// In en, this message translates to:
  /// **'Sign up as a tenant to save homes you like.'**
  String get signUpToSave;

  /// No description provided for @featured.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get featured;

  /// No description provided for @unlockCaption.
  ///
  /// In en, this message translates to:
  /// **'Unlock with a tenant plan'**
  String get unlockCaption;

  /// No description provided for @unlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock everything with a tenant plan'**
  String get unlockTitle;

  /// No description provided for @unlockBody.
  ///
  /// In en, this message translates to:
  /// **'One plan opens every listing on BricksMela while it is active.'**
  String get unlockBody;

  /// No description provided for @unlockPhotos.
  ///
  /// In en, this message translates to:
  /// **'All photos of every home'**
  String get unlockPhotos;

  /// No description provided for @unlockDetails.
  ///
  /// In en, this message translates to:
  /// **'Full details, rooms, rules and charges'**
  String get unlockDetails;

  /// No description provided for @unlockAddress.
  ///
  /// In en, this message translates to:
  /// **'Locality, PIN code and the full address'**
  String get unlockAddress;

  /// No description provided for @unlockContact.
  ///
  /// In en, this message translates to:
  /// **'The owner or broker\'s phone and WhatsApp'**
  String get unlockContact;

  /// No description provided for @unlockReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews, replies and honest signals'**
  String get unlockReviews;

  /// No description provided for @unlockButtonPlain.
  ///
  /// In en, this message translates to:
  /// **'Unlock everything'**
  String get unlockButtonPlain;

  /// No description provided for @previewOnlyPublisher.
  ///
  /// In en, this message translates to:
  /// **'Owners and brokers see the free preview only. Search and tenant plans are for tenant accounts.'**
  String get previewOnlyPublisher;

  /// No description provided for @photoCounter.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total}'**
  String photoCounter(Object index, Object total);

  /// No description provided for @moveInTitle.
  ///
  /// In en, this message translates to:
  /// **'Total move-in cost'**
  String get moveInTitle;

  /// No description provided for @moveInPartial.
  ///
  /// In en, this message translates to:
  /// **'Total of the stated amounts'**
  String get moveInPartial;

  /// No description provided for @moveInNotStated.
  ///
  /// In en, this message translates to:
  /// **'Not stated by the publisher'**
  String get moveInNotStated;

  /// No description provided for @roomOptions.
  ///
  /// In en, this message translates to:
  /// **'Room options'**
  String get roomOptions;

  /// No description provided for @bedsAvailable.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Full} =1{1 bed available} other{{count} beds available}}'**
  String bedsAvailable(int count);

  /// No description provided for @perPerson.
  ///
  /// In en, this message translates to:
  /// **'{amount} / person / month'**
  String perPerson(Object amount);

  /// No description provided for @deposit.
  ///
  /// In en, this message translates to:
  /// **'Security deposit'**
  String get deposit;

  /// No description provided for @keyFacts.
  ///
  /// In en, this message translates to:
  /// **'Key facts'**
  String get keyFacts;

  /// No description provided for @factType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get factType;

  /// No description provided for @factArea.
  ///
  /// In en, this message translates to:
  /// **'Built-up area'**
  String get factArea;

  /// No description provided for @areaSqft.
  ///
  /// In en, this message translates to:
  /// **'{area} sq. ft.'**
  String areaSqft(Object area);

  /// No description provided for @factFloor.
  ///
  /// In en, this message translates to:
  /// **'Floor'**
  String get factFloor;

  /// No description provided for @floorOf.
  ///
  /// In en, this message translates to:
  /// **'{floor} of {total}'**
  String floorOf(Object floor, Object total);

  /// No description provided for @factWashrooms.
  ///
  /// In en, this message translates to:
  /// **'Washrooms'**
  String get factWashrooms;

  /// No description provided for @factAge.
  ///
  /// In en, this message translates to:
  /// **'Property age'**
  String get factAge;

  /// No description provided for @ageYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{New} =1{1 year} other{{count} years}}'**
  String ageYears(int count);

  /// No description provided for @factFacing.
  ///
  /// In en, this message translates to:
  /// **'Facing'**
  String get factFacing;

  /// No description provided for @factFurnishing.
  ///
  /// In en, this message translates to:
  /// **'Furnishing'**
  String get factFurnishing;

  /// No description provided for @amenities.
  ///
  /// In en, this message translates to:
  /// **'Amenities'**
  String get amenities;

  /// No description provided for @furnishingItems.
  ///
  /// In en, this message translates to:
  /// **'What is provided'**
  String get furnishingItems;

  /// No description provided for @food.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get food;

  /// No description provided for @foodExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra {amount} / month'**
  String foodExtra(Object amount);

  /// No description provided for @charges.
  ///
  /// In en, this message translates to:
  /// **'Rent and charges'**
  String get charges;

  /// No description provided for @rent.
  ///
  /// In en, this message translates to:
  /// **'Monthly rent'**
  String get rent;

  /// No description provided for @advanceRent.
  ///
  /// In en, this message translates to:
  /// **'Advance rent'**
  String get advanceRent;

  /// No description provided for @maintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get maintenance;

  /// No description provided for @included.
  ///
  /// In en, this message translates to:
  /// **'Included in rent'**
  String get included;

  /// No description provided for @extraAmount.
  ///
  /// In en, this message translates to:
  /// **'Extra {amount}'**
  String extraAmount(Object amount);

  /// No description provided for @paidSeparately.
  ///
  /// In en, this message translates to:
  /// **'Paid separately'**
  String get paidSeparately;

  /// No description provided for @electricity.
  ///
  /// In en, this message translates to:
  /// **'Electricity'**
  String get electricity;

  /// No description provided for @water.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get water;

  /// No description provided for @brokerage.
  ///
  /// In en, this message translates to:
  /// **'Brokerage'**
  String get brokerage;

  /// No description provided for @negotiable.
  ///
  /// In en, this message translates to:
  /// **'Rent negotiable'**
  String get negotiable;

  /// No description provided for @depositTerms.
  ///
  /// In en, this message translates to:
  /// **'Deposit refund'**
  String get depositTerms;

  /// No description provided for @rules.
  ///
  /// In en, this message translates to:
  /// **'House rules'**
  String get rules;

  /// No description provided for @whoCanStay.
  ///
  /// In en, this message translates to:
  /// **'Who can stay'**
  String get whoCanStay;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'For'**
  String get gender;

  /// No description provided for @ruleCouples.
  ///
  /// In en, this message translates to:
  /// **'Unmarried couples'**
  String get ruleCouples;

  /// No description provided for @ruleVisitors.
  ///
  /// In en, this message translates to:
  /// **'Visitors'**
  String get ruleVisitors;

  /// No description provided for @ruleOvernight.
  ///
  /// In en, this message translates to:
  /// **'Overnight guests'**
  String get ruleOvernight;

  /// No description provided for @ruleSmoking.
  ///
  /// In en, this message translates to:
  /// **'Smoking'**
  String get ruleSmoking;

  /// No description provided for @ruleAlcohol.
  ///
  /// In en, this message translates to:
  /// **'Alcohol'**
  String get ruleAlcohol;

  /// No description provided for @rulePets.
  ///
  /// In en, this message translates to:
  /// **'Pets'**
  String get rulePets;

  /// No description provided for @ruleNonVeg.
  ///
  /// In en, this message translates to:
  /// **'Non-veg cooking'**
  String get ruleNonVeg;

  /// No description provided for @ruleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner lives on premises'**
  String get ruleOwner;

  /// No description provided for @allowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get allowed;

  /// No description provided for @notAllowed.
  ///
  /// In en, this message translates to:
  /// **'Not allowed'**
  String get notAllowed;

  /// No description provided for @gate.
  ///
  /// In en, this message translates to:
  /// **'Gate timings'**
  String get gate;

  /// No description provided for @gateHours.
  ///
  /// In en, this message translates to:
  /// **'{open} to {close}'**
  String gateHours(Object open, Object close);

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Rental terms'**
  String get terms;

  /// No description provided for @availability.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get availability;

  /// No description provided for @agreement.
  ///
  /// In en, this message translates to:
  /// **'Agreement'**
  String get agreement;

  /// No description provided for @lockIn.
  ///
  /// In en, this message translates to:
  /// **'Lock-in period'**
  String get lockIn;

  /// No description provided for @notice.
  ///
  /// In en, this message translates to:
  /// **'Notice period'**
  String get notice;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @locationExact.
  ///
  /// In en, this message translates to:
  /// **'Exact location'**
  String get locationExact;

  /// No description provided for @locationApprox.
  ///
  /// In en, this message translates to:
  /// **'Approximate location'**
  String get locationApprox;

  /// No description provided for @aboutKm.
  ///
  /// In en, this message translates to:
  /// **'About {km} km away'**
  String aboutKm(Object km);

  /// No description provided for @exactKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String exactKm(Object km);

  /// No description provided for @addressOnCall.
  ///
  /// In en, this message translates to:
  /// **'Exact address shared on call'**
  String get addressOnCall;

  /// No description provided for @landmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark'**
  String get landmark;

  /// No description provided for @nearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby places'**
  String get nearby;

  /// No description provided for @asStated.
  ///
  /// In en, this message translates to:
  /// **'As stated by the publisher'**
  String get asStated;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About this home'**
  String get about;

  /// No description provided for @signalNewToday.
  ///
  /// In en, this message translates to:
  /// **'New today'**
  String get signalNewToday;

  /// No description provided for @signalUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {when}'**
  String signalUpdated(Object when);

  /// No description provided for @signalViewed.
  ///
  /// In en, this message translates to:
  /// **'{count} people viewed today'**
  String signalViewed(Object count);

  /// No description provided for @signalSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved by {count} people'**
  String signalSaved(Object count);

  /// No description provided for @signalBelowTypical.
  ///
  /// In en, this message translates to:
  /// **'Below typical rent for this area'**
  String get signalBelowTypical;

  /// No description provided for @signalConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Recently confirmed'**
  String get signalConfirmed;

  /// No description provided for @signalNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed recently'**
  String get signalNotConfirmed;

  /// No description provided for @publisherSince.
  ///
  /// In en, this message translates to:
  /// **'On BricksMela since {date}'**
  String publisherSince(Object date);

  /// No description provided for @whatsappVerified.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp verified'**
  String get whatsappVerified;

  /// No description provided for @showNumber.
  ///
  /// In en, this message translates to:
  /// **'Show number'**
  String get showNumber;

  /// No description provided for @bestTime.
  ///
  /// In en, this message translates to:
  /// **'Best time to call: {window}'**
  String bestTime(Object window);

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @whatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsapp;

  /// No description provided for @whatsappMessage.
  ///
  /// In en, this message translates to:
  /// **'Hi, I found \"{name}\" on BricksMela and I am interested. Is it still available?'**
  String whatsappMessage(Object name);

  /// No description provided for @contactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact {name}'**
  String contactTitle(Object name);

  /// No description provided for @tapsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} number views left today'**
  String tapsLeft(Object count);

  /// No description provided for @cannotOpen.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open that app on this device.'**
  String get cannotOpen;

  /// No description provided for @tag.
  ///
  /// In en, this message translates to:
  /// **'I am interested'**
  String get tag;

  /// No description provided for @tagged.
  ///
  /// In en, this message translates to:
  /// **'Interest sent'**
  String get tagged;

  /// No description provided for @tagTitle.
  ///
  /// In en, this message translates to:
  /// **'Share your interest'**
  String get tagTitle;

  /// No description provided for @tagIntro.
  ///
  /// In en, this message translates to:
  /// **'Tag is optional. The owner sees only what you choose to share below, and only after you confirm.'**
  String get tagIntro;

  /// No description provided for @tagShareName.
  ///
  /// In en, this message translates to:
  /// **'Your name: {name}'**
  String tagShareName(Object name);

  /// No description provided for @tagShareVia.
  ///
  /// In en, this message translates to:
  /// **'How may they contact you on +91 {number}?'**
  String tagShareVia(Object number);

  /// No description provided for @tagShareNumberPending.
  ///
  /// In en, this message translates to:
  /// **'How may they contact you? You will verify your WhatsApp number next.'**
  String get tagShareNumberPending;

  /// No description provided for @tagMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get tagMessage;

  /// No description provided for @tagMessageHint.
  ///
  /// In en, this message translates to:
  /// **'For example, when you would like to visit'**
  String get tagMessageHint;

  /// No description provided for @tagRoomOption.
  ///
  /// In en, this message translates to:
  /// **'Room option you are interested in'**
  String get tagRoomOption;

  /// No description provided for @tagConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to share these details with the publisher of this listing.'**
  String get tagConsent;

  /// No description provided for @tagNeedMethod.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one way to be contacted.'**
  String get tagNeedMethod;

  /// No description provided for @tagConfirm.
  ///
  /// In en, this message translates to:
  /// **'Send my interest'**
  String get tagConfirm;

  /// No description provided for @tagSent.
  ///
  /// In en, this message translates to:
  /// **'Interest sent. The publisher can now contact you.'**
  String get tagSent;

  /// No description provided for @tagWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw interest'**
  String get tagWithdraw;

  /// No description provided for @tagWithdrawTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw your interest?'**
  String get tagWithdrawTitle;

  /// No description provided for @tagWithdrawBody.
  ///
  /// In en, this message translates to:
  /// **'The publisher will no longer see your number. You can Tag again later.'**
  String get tagWithdrawBody;

  /// No description provided for @tagWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Your interest has been withdrawn.'**
  String get tagWithdrawn;

  /// No description provided for @reviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviews;

  /// No description provided for @reviewWrite.
  ///
  /// In en, this message translates to:
  /// **'Rate this home'**
  String get reviewWrite;

  /// No description provided for @reviewEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit your review'**
  String get reviewEdit;

  /// No description provided for @reviewStars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String reviewStars(int count);

  /// No description provided for @reviewComment.
  ///
  /// In en, this message translates to:
  /// **'Your comment'**
  String get reviewComment;

  /// No description provided for @reviewHint.
  ///
  /// In en, this message translates to:
  /// **'What should the next tenant know?'**
  String get reviewHint;

  /// No description provided for @reviewSaved.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Your review has been submitted.'**
  String get reviewSaved;

  /// No description provided for @reviewDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete my review'**
  String get reviewDelete;

  /// No description provided for @reviewDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your review has been deleted.'**
  String get reviewDeleted;

  /// No description provided for @reviewNeedsTag.
  ///
  /// In en, this message translates to:
  /// **'You can review a home after you Tag it, while your plan is active.'**
  String get reviewNeedsTag;

  /// No description provided for @ownerReply.
  ///
  /// In en, this message translates to:
  /// **'Reply from the publisher'**
  String get ownerReply;

  /// No description provided for @alsoListedBy.
  ///
  /// In en, this message translates to:
  /// **'Also listed by'**
  String get alsoListedBy;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this listing'**
  String get reportTitle;

  /// No description provided for @reportReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this review'**
  String get reportReviewTitle;

  /// No description provided for @reportReason.
  ///
  /// In en, this message translates to:
  /// **'What is wrong?'**
  String get reportReason;

  /// No description provided for @reportNote.
  ///
  /// In en, this message translates to:
  /// **'Anything else we should know?'**
  String get reportNote;

  /// No description provided for @reportSend.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Thank you. We will review it and tell you the outcome.'**
  String get reportSent;

  /// No description provided for @favouritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get favouritesTitle;

  /// No description provided for @favouritesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No favourites yet'**
  String get favouritesEmptyTitle;

  /// No description provided for @favouritesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any home to keep it here.'**
  String get favouritesEmptyBody;

  /// No description provided for @favouritesSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign up as a tenant to save homes and compare them.'**
  String get favouritesSignedOut;

  /// No description provided for @startSearching.
  ///
  /// In en, this message translates to:
  /// **'Search homes'**
  String get startSearching;

  /// No description provided for @compare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get compare;

  /// No description provided for @compareSelected.
  ///
  /// In en, this message translates to:
  /// **'Compare ({count})'**
  String compareSelected(Object count);

  /// No description provided for @comparePick.
  ///
  /// In en, this message translates to:
  /// **'Select 2 or 3 homes to compare'**
  String get comparePick;

  /// No description provided for @compareLocked.
  ///
  /// In en, this message translates to:
  /// **'Unlock to compare'**
  String get compareLocked;

  /// No description provided for @compareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare homes'**
  String get compareTitle;

  /// No description provided for @selectForCompare.
  ///
  /// In en, this message translates to:
  /// **'Select to compare'**
  String get selectForCompare;

  /// No description provided for @taggedTitle.
  ///
  /// In en, this message translates to:
  /// **'Tagged'**
  String get taggedTitle;

  /// No description provided for @taggedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing tagged yet'**
  String get taggedEmptyTitle;

  /// No description provided for @taggedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'When you tell an owner you are interested, the home appears here.'**
  String get taggedEmptyBody;

  /// No description provided for @taggedOn.
  ///
  /// In en, this message translates to:
  /// **'Tagged on {date}'**
  String taggedOn(Object date);

  /// No description provided for @taggedShared.
  ///
  /// In en, this message translates to:
  /// **'You shared: {methods}'**
  String taggedShared(Object methods);

  /// No description provided for @withdrawnOn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get withdrawnOn;

  /// No description provided for @contactHidden.
  ///
  /// In en, this message translates to:
  /// **'Subscribe again to see the contact details.'**
  String get contactHidden;

  /// No description provided for @rate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rate;

  /// No description provided for @yourRating.
  ///
  /// In en, this message translates to:
  /// **'Your rating: {stars}'**
  String yourRating(Object stars);

  /// No description provided for @listingGone.
  ///
  /// In en, this message translates to:
  /// **'This listing is no longer available.'**
  String get listingGone;

  /// No description provided for @listingGoneBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been rented out or removed by the publisher.'**
  String get listingGoneBody;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share listing'**
  String get share;

  /// No description provided for @whatsappOn.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp: +91 {number}'**
  String whatsappOn(Object number);

  /// No description provided for @idVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified ID'**
  String get idVerified;
}

class _ListingL10nDelegate extends LocalizationsDelegate<ListingL10n> {
  const _ListingL10nDelegate();

  @override
  Future<ListingL10n> load(Locale locale) {
    return SynchronousFuture<ListingL10n>(lookupListingL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_ListingL10nDelegate old) => false;
}

ListingL10n lookupListingL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return ListingL10nEn();
  }

  throw FlutterError(
    'ListingL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
