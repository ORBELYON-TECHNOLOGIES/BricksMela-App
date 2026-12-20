import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'leads_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of LeadsL10n
/// returned by `LeadsL10n.of(context)`.
///
/// Applications need to include `LeadsL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/leads_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: LeadsL10n.localizationsDelegates,
///   supportedLocales: LeadsL10n.supportedLocales,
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
/// be consistent with the languages listed in the LeadsL10n.supportedLocales
/// property.
abstract class LeadsL10n {
  LeadsL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static LeadsL10n of(BuildContext context) {
    return Localizations.of<LeadsL10n>(context, LeadsL10n)!;
  }

  static const LocalizationsDelegate<LeadsL10n> delegate = _LeadsL10nDelegate();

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

  /// No description provided for @hello.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String hello(Object name);

  /// No description provided for @liveListings.
  ///
  /// In en, this message translates to:
  /// **'Live listings'**
  String get liveListings;

  /// No description provided for @newLeads.
  ///
  /// In en, this message translates to:
  /// **'New leads'**
  String get newLeads;

  /// No description provided for @viewsWeek.
  ///
  /// In en, this message translates to:
  /// **'Views this week'**
  String get viewsWeek;

  /// No description provided for @avgRating.
  ///
  /// In en, this message translates to:
  /// **'Average rating'**
  String get avgRating;

  /// No description provided for @noRating.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get noRating;

  /// No description provided for @planCard.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get planCard;

  /// No description provided for @planActive.
  ///
  /// In en, this message translates to:
  /// **'Active until {date}'**
  String planActive(Object date);

  /// No description provided for @planWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your first live listing'**
  String get planWaiting;

  /// No description provided for @planNone.
  ///
  /// In en, this message translates to:
  /// **'No active plan'**
  String get planNone;

  /// No description provided for @planEnded.
  ///
  /// In en, this message translates to:
  /// **'Your plan has ended'**
  String get planEnded;

  /// No description provided for @managePlan.
  ///
  /// In en, this message translates to:
  /// **'Manage plan'**
  String get managePlan;

  /// No description provided for @choosePlan.
  ///
  /// In en, this message translates to:
  /// **'Choose a plan'**
  String get choosePlan;

  /// No description provided for @availabilityBanner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 listing needs an availability confirmation.} other{{count} listings need an availability confirmation.}}'**
  String availabilityBanner(int count);

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// No description provided for @analytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// No description provided for @analyticsCaption.
  ///
  /// In en, this message translates to:
  /// **'Views, saves, number taps and Tags'**
  String get analyticsCaption;

  /// No description provided for @reviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviews;

  /// No description provided for @reviewsCaption.
  ///
  /// In en, this message translates to:
  /// **'Read ratings and reply'**
  String get reviewsCaption;

  /// No description provided for @postFirst.
  ///
  /// In en, this message translates to:
  /// **'Post your first property'**
  String get postFirst;

  /// No description provided for @postFirstBody.
  ///
  /// In en, this message translates to:
  /// **'Your dashboard fills with leads and analytics once a listing is live.'**
  String get postFirstBody;

  /// No description provided for @postProperty.
  ///
  /// In en, this message translates to:
  /// **'Post property'**
  String get postProperty;

  /// No description provided for @range7.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get range7;

  /// No description provided for @range30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get range30;

  /// No description provided for @range90.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get range90;

  /// No description provided for @rangeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get rangeCustom;

  /// No description provided for @rangeCustomDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String rangeCustomDays(Object count);

  /// No description provided for @allListings.
  ///
  /// In en, this message translates to:
  /// **'All listings'**
  String get allListings;

  /// No description provided for @viewsChart.
  ///
  /// In en, this message translates to:
  /// **'Views per day'**
  String get viewsChart;

  /// No description provided for @viewsChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'Views per day over the last {count} days, {total} in total'**
  String viewsChartSemantics(Object count, Object total);

  /// No description provided for @views.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get views;

  /// No description provided for @uniqueViewers.
  ///
  /// In en, this message translates to:
  /// **'Unique viewers'**
  String get uniqueViewers;

  /// No description provided for @favourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get favourites;

  /// No description provided for @numberTaps.
  ///
  /// In en, this message translates to:
  /// **'Number taps'**
  String get numberTaps;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @conversion.
  ///
  /// In en, this message translates to:
  /// **'Conversion (Tags / unique viewers)'**
  String get conversion;

  /// No description provided for @countsOnly.
  ///
  /// In en, this message translates to:
  /// **'Counts only. A tenant\'s name and number reach you only through a Tag they confirm.'**
  String get countsOnly;

  /// No description provided for @reviewsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get reviewsEmptyTitle;

  /// No description provided for @reviewsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tenants who Tagged your listing can rate it. Their reviews appear here.'**
  String get reviewsEmptyBody;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @editReply.
  ///
  /// In en, this message translates to:
  /// **'Edit reply'**
  String get editReply;

  /// No description provided for @replyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your public reply'**
  String get replyTitle;

  /// No description provided for @replyHint.
  ///
  /// In en, this message translates to:
  /// **'Be courteous. One public reply per review. Contact details are removed.'**
  String get replyHint;

  /// No description provided for @replySaved.
  ///
  /// In en, this message translates to:
  /// **'Your reply has been posted.'**
  String get replySaved;

  /// No description provided for @yourReply.
  ///
  /// In en, this message translates to:
  /// **'Your reply'**
  String get yourReply;

  /// No description provided for @reportReview.
  ///
  /// In en, this message translates to:
  /// **'Report this review'**
  String get reportReview;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Thank you. A moderator will review it.'**
  String get reportSent;

  /// No description provided for @starsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String starsCount(int count);

  /// No description provided for @leadsTitle.
  ///
  /// In en, this message translates to:
  /// **'Leads'**
  String get leadsTitle;

  /// No description provided for @leadsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by name or listing'**
  String get leadsSearch;

  /// No description provided for @leadsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get leadsAll;

  /// No description provided for @leadsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No leads yet'**
  String get leadsEmptyTitle;

  /// No description provided for @leadsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'When a tenant Tags your property, their details appear here at once.'**
  String get leadsEmptyBody;

  /// No description provided for @leadsNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No leads match your search.'**
  String get leadsNoMatch;

  /// No description provided for @leadFor.
  ///
  /// In en, this message translates to:
  /// **'For {listing}'**
  String leadFor(Object listing);

  /// No description provided for @leadOption.
  ///
  /// In en, this message translates to:
  /// **'Room option'**
  String get leadOption;

  /// No description provided for @withdrawn.
  ///
  /// In en, this message translates to:
  /// **'Interest withdrawn'**
  String get withdrawn;

  /// No description provided for @withdrawnBody.
  ///
  /// In en, this message translates to:
  /// **'The tenant withdrew their interest, so their number is no longer available.'**
  String get withdrawnBody;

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
  /// **'Hi {name}, thank you for your interest in “{listing}” on BricksMela.'**
  String whatsappMessage(Object name, Object listing);

  /// No description provided for @cannotOpen.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open that app on this device.'**
  String get cannotOpen;

  /// No description provided for @leadTitle.
  ///
  /// In en, this message translates to:
  /// **'Lead'**
  String get leadTitle;

  /// No description provided for @leadId.
  ///
  /// In en, this message translates to:
  /// **'Lead ID'**
  String get leadId;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get received;

  /// No description provided for @sharedContact.
  ///
  /// In en, this message translates to:
  /// **'Shared contact'**
  String get sharedContact;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @statusHint.
  ///
  /// In en, this message translates to:
  /// **'Set any status at any time. A closed lead can be reopened.'**
  String get statusHint;

  /// No description provided for @visitAt.
  ///
  /// In en, this message translates to:
  /// **'Visit date and time'**
  String get visitAt;

  /// No description provided for @visitSet.
  ///
  /// In en, this message translates to:
  /// **'Set visit time'**
  String get visitSet;

  /// No description provided for @visitClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get visitClear;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Private notes'**
  String get notes;

  /// No description provided for @notesHint.
  ///
  /// In en, this message translates to:
  /// **'Only you can see these notes.'**
  String get notesHint;

  /// No description provided for @notesSave.
  ///
  /// In en, this message translates to:
  /// **'Save notes'**
  String get notesSave;

  /// No description provided for @notesSaved.
  ///
  /// In en, this message translates to:
  /// **'Notes saved.'**
  String get notesSaved;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'Status history'**
  String get history;

  /// No description provided for @convertedHint.
  ///
  /// In en, this message translates to:
  /// **'Converted? Mark the listing as rented, or reduce the available beds, from Listings.'**
  String get convertedHint;

  /// No description provided for @openListings.
  ///
  /// In en, this message translates to:
  /// **'Open Listings'**
  String get openListings;

  /// No description provided for @noExport.
  ///
  /// In en, this message translates to:
  /// **'Leads cannot be exported, to protect tenants\' privacy.'**
  String get noExport;
}

class _LeadsL10nDelegate extends LocalizationsDelegate<LeadsL10n> {
  const _LeadsL10nDelegate();

  @override
  Future<LeadsL10n> load(Locale locale) {
    return SynchronousFuture<LeadsL10n>(lookupLeadsL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_LeadsL10nDelegate old) => false;
}

LeadsL10n lookupLeadsL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return LeadsL10nEn();
  }

  throw FlutterError(
    'LeadsL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
