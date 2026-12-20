import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'admin_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AdminL10n
/// returned by `AdminL10n.of(context)`.
///
/// Applications need to include `AdminL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/admin_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AdminL10n.localizationsDelegates,
///   supportedLocales: AdminL10n.supportedLocales,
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
/// be consistent with the languages listed in the AdminL10n.supportedLocales
/// property.
abstract class AdminL10n {
  AdminL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AdminL10n of(BuildContext context) {
    return Localizations.of<AdminL10n>(context, AdminL10n)!;
  }

  static const LocalizationsDelegate<AdminL10n> delegate = _AdminL10nDelegate();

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
  /// **'BricksMela Admin'**
  String get appName;

  /// No description provided for @poweredBy.
  ///
  /// In en, this message translates to:
  /// **'Powered by ORBELYON TECHNOLOGIES'**
  String get poweredBy;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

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

  /// No description provided for @errTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errTitle;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach the server. Check your connection and try again.'**
  String get errNetwork;

  /// No description provided for @errServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on the server. Please try again.'**
  String get errServer;

  /// No description provided for @errForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to do this.'**
  String get errForbidden;

  /// No description provided for @errUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'The email, password or code is not correct.'**
  String get errUnauthorized;

  /// No description provided for @errInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired.'**
  String get errInvalidCode;

  /// No description provided for @errValidation.
  ///
  /// In en, this message translates to:
  /// **'Please correct the highlighted fields.'**
  String get errValidation;

  /// No description provided for @errRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment.'**
  String get errRateLimited;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'That record no longer exists.'**
  String get errNotFound;

  /// No description provided for @errConflict.
  ///
  /// In en, this message translates to:
  /// **'This was changed by someone else. Refresh and try again.'**
  String get errConflict;

  /// No description provided for @configMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'App not configured'**
  String get configMissingTitle;

  /// No description provided for @configMissingBody.
  ///
  /// In en, this message translates to:
  /// **'This build has no API address. Build it with --dart-define=BM_ADMIN_API_BASE_URL=https://api.bricksmela.com/admin/v1'**
  String get configMissingBody;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff sign in'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For BricksMela Super Admins and Admins only.'**
  String get loginSubtitle;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get email;

  /// No description provided for @emailError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get emailError;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordError.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get passwordError;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show or hide password'**
  String get showPassword;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @totpTitle.
  ///
  /// In en, this message translates to:
  /// **'Authenticator code'**
  String get totpTitle;

  /// No description provided for @totpBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your authenticator app.'**
  String get totpBody;

  /// No description provided for @totpConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This action needs your authenticator code again.'**
  String get totpConfirmBody;

  /// No description provided for @totpLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get totpLabel;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @sessionNote.
  ///
  /// In en, this message translates to:
  /// **'Staff sessions end after 8 hours.'**
  String get sessionNote;

  /// No description provided for @superAdmin.
  ///
  /// In en, this message translates to:
  /// **'Super Admin'**
  String get superAdmin;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @noAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'No access'**
  String get noAccessTitle;

  /// No description provided for @noAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Your account has not been given this permission. Ask a Super Admin if you need it.'**
  String get noAccessBody;

  /// No description provided for @featureLabel.
  ///
  /// In en, this message translates to:
  /// **'{feature, select, dashboard{Dashboard} moderation{Moderation} users{Users} tickets{Support tickets} refunds{Refunds} prices{Plan prices} promoCodes{Promo codes} settings{Settings} staff{Staff and permissions} audit{Audit log} content{Content} other{Section}}'**
  String featureLabel(String feature);

  /// No description provided for @actionLabel.
  ///
  /// In en, this message translates to:
  /// **'{action, select, view{View} create{Create} edit{Edit} approve{Approve} delete{Delete} other{Action}}'**
  String actionLabel(String action);

  /// No description provided for @roleLabel.
  ///
  /// In en, this message translates to:
  /// **'{role, select, owner{Owner} broker{Broker} tenant{Tenant} other{User}}'**
  String roleLabel(String role);

  /// No description provided for @accountStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'{status, select, active{Active} suspended{Suspended} banned{Banned} other{Unknown}}'**
  String accountStatusLabel(String status);

  /// No description provided for @decisionLabel.
  ///
  /// In en, this message translates to:
  /// **'{decision, select, approve{Approve} requestChanges{Request changes} reject{Reject} askDocuments{Ask for documents} suspend{Suspend} banPublisher{Ban publisher} other{Decide}}'**
  String decisionLabel(String decision);

  /// No description provided for @ticketStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'{status, select, open{Open} inProgress{In progress} waitingForUser{Waiting for user} resolved{Resolved} closed{Closed} other{Unknown}}'**
  String ticketStatusLabel(String status);

  /// No description provided for @refundStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'{status, select, due{Refund due} approved{Approved} paid{Paid} rejected{Rejected} failed{Failed} other{Unknown}}'**
  String refundStatusLabel(String status);

  /// No description provided for @promoKindLabel.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, percentOff{Percent off} flatOff{Flat amount off} extraDays{Extra free days} freeTrial{Free trial} other{Promo}}'**
  String promoKindLabel(String kind);

  /// No description provided for @listingStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'{status, select, draft{Draft} pendingReview{Pending review} changesRequested{Changes requested} live{Live} liveNotConfirmed{Live - not confirmed} pausedNotConfirmed{Paused - not confirmed} pausedPlanExpired{Paused - plan expired} pausedByPublisher{Paused by publisher} full{Full} rented{Rented} suspended{Suspended} rejected{Rejected} deleted{Deleted} other{Unknown}}'**
  String listingStatusLabel(String status);

  /// No description provided for @kpiNewUsers.
  ///
  /// In en, this message translates to:
  /// **'New users today'**
  String get kpiNewUsers;

  /// No description provided for @kpiQueue.
  ///
  /// In en, this message translates to:
  /// **'Moderation queue'**
  String get kpiQueue;

  /// No description provided for @kpiQueueAge.
  ///
  /// In en, this message translates to:
  /// **'Oldest item: {hours} h'**
  String kpiQueueAge(Object hours);

  /// No description provided for @kpiSubscriptions.
  ///
  /// In en, this message translates to:
  /// **'Active subscriptions'**
  String get kpiSubscriptions;

  /// No description provided for @kpiTags.
  ///
  /// In en, this message translates to:
  /// **'Tags today'**
  String get kpiTags;

  /// No description provided for @kpiRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue this month'**
  String get kpiRevenue;

  /// No description provided for @kpiRefunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds pending'**
  String get kpiRefunds;

  /// No description provided for @kpiErrors.
  ///
  /// In en, this message translates to:
  /// **'Server error rate'**
  String get kpiErrors;

  /// No description provided for @listingsByStatus.
  ///
  /// In en, this message translates to:
  /// **'Listings by status'**
  String get listingsByStatus;

  /// No description provided for @revenueByPlan.
  ///
  /// In en, this message translates to:
  /// **'Revenue by plan'**
  String get revenueByPlan;

  /// No description provided for @usersByRole.
  ///
  /// In en, this message translates to:
  /// **'New users by role'**
  String get usersByRole;

  /// No description provided for @topCities.
  ///
  /// In en, this message translates to:
  /// **'Top cities'**
  String get topCities;

  /// No description provided for @queueEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'The queue is clear'**
  String get queueEmptyTitle;

  /// No description provided for @queueEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Every flagged listing has been decided.'**
  String get queueEmptyBody;

  /// No description provided for @queueAge.
  ///
  /// In en, this message translates to:
  /// **'Waiting {hours} h'**
  String queueAge(Object hours);

  /// No description provided for @queueTarget.
  ///
  /// In en, this message translates to:
  /// **'Decide within 24 hours. Amber at 12 hours, red at 24.'**
  String get queueTarget;

  /// No description provided for @flags.
  ///
  /// In en, this message translates to:
  /// **'Flags'**
  String get flags;

  /// No description provided for @noFlags.
  ///
  /// In en, this message translates to:
  /// **'No automatic flags'**
  String get noFlags;

  /// No description provided for @submittedBy.
  ///
  /// In en, this message translates to:
  /// **'{name} ({role})'**
  String submittedBy(Object name, Object role);

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review listing'**
  String get reviewTitle;

  /// No description provided for @photos.
  ///
  /// In en, this message translates to:
  /// **'Photos and safety check'**
  String get photos;

  /// No description provided for @photoSafe.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get photoSafe;

  /// No description provided for @photoFlagged.
  ///
  /// In en, this message translates to:
  /// **'Flagged: {reason}'**
  String photoFlagged(Object reason);

  /// No description provided for @publisherHistory.
  ///
  /// In en, this message translates to:
  /// **'Publisher history'**
  String get publisherHistory;

  /// No description provided for @historyLine.
  ///
  /// In en, this message translates to:
  /// **'{live} live, {rejected} rejected, {reports} reports'**
  String historyLine(Object live, Object rejected, Object reports);

  /// No description provided for @duplicates.
  ///
  /// In en, this message translates to:
  /// **'Possible duplicates'**
  String get duplicates;

  /// No description provided for @declaration.
  ///
  /// In en, this message translates to:
  /// **'Signed declaration'**
  String get declaration;

  /// No description provided for @declarationLine.
  ///
  /// In en, this message translates to:
  /// **'Version {version}, signed {date} as “{name}”'**
  String declarationLine(Object version, Object date, Object name);

  /// No description provided for @declarationHash.
  ///
  /// In en, this message translates to:
  /// **'SHA-256'**
  String get declarationHash;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdf;

  /// No description provided for @exportRequested.
  ///
  /// In en, this message translates to:
  /// **'The PDF is being prepared and will open when ready.'**
  String get exportRequested;

  /// No description provided for @keyword.
  ///
  /// In en, this message translates to:
  /// **'Top keyword'**
  String get keyword;

  /// No description provided for @aliases.
  ///
  /// In en, this message translates to:
  /// **'Search aliases'**
  String get aliases;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @decide.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get decide;

  /// No description provided for @reasonCode.
  ///
  /// In en, this message translates to:
  /// **'Reason code'**
  String get reasonCode;

  /// No description provided for @reasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a reason code.'**
  String get reasonRequired;

  /// No description provided for @messageToPublisher.
  ///
  /// In en, this message translates to:
  /// **'Message to the publisher'**
  String get messageToPublisher;

  /// No description provided for @decisionSaved.
  ///
  /// In en, this message translates to:
  /// **'Decision recorded. The publisher has been notified.'**
  String get decisionSaved;

  /// No description provided for @usersSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by name or email'**
  String get usersSearch;

  /// No description provided for @usersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No users match your search.'**
  String get usersEmpty;

  /// No description provided for @joined.
  ///
  /// In en, this message translates to:
  /// **'Joined {date}'**
  String joined(Object date);

  /// No description provided for @userListings.
  ///
  /// In en, this message translates to:
  /// **'{count} listings'**
  String userListings(Object count);

  /// No description provided for @suspend7.
  ///
  /// In en, this message translates to:
  /// **'Suspend 7 days'**
  String get suspend7;

  /// No description provided for @suspend30.
  ///
  /// In en, this message translates to:
  /// **'Suspend 30 days'**
  String get suspend30;

  /// No description provided for @suspendOpen.
  ///
  /// In en, this message translates to:
  /// **'Suspend until resolved'**
  String get suspendOpen;

  /// No description provided for @ban.
  ///
  /// In en, this message translates to:
  /// **'Ban permanently'**
  String get ban;

  /// No description provided for @reinstate.
  ///
  /// In en, this message translates to:
  /// **'Lift suspension'**
  String get reinstate;

  /// No description provided for @resetSessions.
  ///
  /// In en, this message translates to:
  /// **'Sign out all devices'**
  String get resetSessions;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export user\'s data'**
  String get exportData;

  /// No description provided for @userActionTitle.
  ///
  /// In en, this message translates to:
  /// **'Reason for this action'**
  String get userActionTitle;

  /// No description provided for @userActionSaved.
  ///
  /// In en, this message translates to:
  /// **'Done. The user has been notified.'**
  String get userActionSaved;

  /// No description provided for @banWarning.
  ///
  /// In en, this message translates to:
  /// **'A ban removes all listings, ends plans without refund and blocks the email and number forever.'**
  String get banWarning;

  /// No description provided for @readOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Staff see read-only records. There is no “view as user”.'**
  String get readOnlyNote;

  /// No description provided for @ticketsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tickets need a reply.'**
  String get ticketsEmpty;

  /// No description provided for @ticketFrom.
  ///
  /// In en, this message translates to:
  /// **'{name}  ·  {category}'**
  String ticketFrom(Object name, Object category);

  /// No description provided for @ticketAge.
  ///
  /// In en, this message translates to:
  /// **'Opened {hours} h ago'**
  String ticketAge(Object hours);

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @replyHint.
  ///
  /// In en, this message translates to:
  /// **'Write a reply to the user'**
  String get replyHint;

  /// No description provided for @markResolved.
  ///
  /// In en, this message translates to:
  /// **'Mark resolved'**
  String get markResolved;

  /// No description provided for @replySent.
  ///
  /// In en, this message translates to:
  /// **'Reply sent.'**
  String get replySent;

  /// No description provided for @refundsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No refunds are waiting.'**
  String get refundsEmpty;

  /// No description provided for @refundLine.
  ///
  /// In en, this message translates to:
  /// **'{plan}  ·  {amount} incl. GST'**
  String refundLine(Object plan, Object amount);

  /// No description provided for @refundReason.
  ///
  /// In en, this message translates to:
  /// **'Every listing under this plan was rejected and none went live.'**
  String get refundReason;

  /// No description provided for @approveRefund.
  ///
  /// In en, this message translates to:
  /// **'Approve refund'**
  String get approveRefund;

  /// No description provided for @refundApproved.
  ///
  /// In en, this message translates to:
  /// **'Refund approved. It goes back through the original channel with a credit note.'**
  String get refundApproved;

  /// No description provided for @pricesNote.
  ///
  /// In en, this message translates to:
  /// **'A price change creates a new version. It never changes a past order, and existing auto-renew subscriptions keep their agreed price.'**
  String get pricesNote;

  /// No description provided for @planLine.
  ///
  /// In en, this message translates to:
  /// **'{audience} plan, {days} days'**
  String planLine(Object audience, Object days);

  /// No description provided for @audienceLabel.
  ///
  /// In en, this message translates to:
  /// **'{audience, select, publisher{Publisher} tenant{Tenant} boost{Boost} other{Plan}}'**
  String audienceLabel(String audience);

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price (before GST)'**
  String get price;

  /// No description provided for @shownPrice.
  ///
  /// In en, this message translates to:
  /// **'Reference price (before GST)'**
  String get shownPrice;

  /// No description provided for @priceVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String priceVersion(Object version);

  /// No description provided for @playSynced.
  ///
  /// In en, this message translates to:
  /// **'Google Play matches'**
  String get playSynced;

  /// No description provided for @playPending.
  ///
  /// In en, this message translates to:
  /// **'Google Play sync pending'**
  String get playPending;

  /// No description provided for @editPrice.
  ///
  /// In en, this message translates to:
  /// **'Change price'**
  String get editPrice;

  /// No description provided for @priceSaved.
  ///
  /// In en, this message translates to:
  /// **'New price version published.'**
  String get priceSaved;

  /// No description provided for @amountError.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of rupees.'**
  String get amountError;

  /// No description provided for @promoNew.
  ///
  /// In en, this message translates to:
  /// **'New promo code'**
  String get promoNew;

  /// No description provided for @promoCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get promoCode;

  /// No description provided for @promoCodeError.
  ///
  /// In en, this message translates to:
  /// **'Use 4 to 20 letters or digits.'**
  String get promoCodeError;

  /// No description provided for @promoKind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get promoKind;

  /// No description provided for @promoValue.
  ///
  /// In en, this message translates to:
  /// **'Value (percent, rupees or days)'**
  String get promoValue;

  /// No description provided for @promoTotalLimit.
  ///
  /// In en, this message translates to:
  /// **'Total uses'**
  String get promoTotalLimit;

  /// No description provided for @promoPerUser.
  ///
  /// In en, this message translates to:
  /// **'Uses per user'**
  String get promoPerUser;

  /// No description provided for @promoFirstOnly.
  ///
  /// In en, this message translates to:
  /// **'First purchase only'**
  String get promoFirstOnly;

  /// No description provided for @promoUsage.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit} used'**
  String promoUsage(Object used, Object limit);

  /// No description provided for @promoPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get promoPause;

  /// No description provided for @promoResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get promoResume;

  /// No description provided for @promoPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get promoPaused;

  /// No description provided for @promoActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get promoActive;

  /// No description provided for @promoSaved.
  ///
  /// In en, this message translates to:
  /// **'Promo code saved.'**
  String get promoSaved;

  /// No description provided for @promosEmpty.
  ///
  /// In en, this message translates to:
  /// **'No promo codes yet.'**
  String get promosEmpty;

  /// No description provided for @promoRazorpayNote.
  ///
  /// In en, this message translates to:
  /// **'Promo codes apply to online payments only. One code per order; codes are never combined.'**
  String get promoRazorpayNote;

  /// No description provided for @settingsNote.
  ///
  /// In en, this message translates to:
  /// **'Every change is audited and takes effect without an app release.'**
  String get settingsNote;

  /// No description provided for @settingSaved.
  ///
  /// In en, this message translates to:
  /// **'Setting saved.'**
  String get settingSaved;

  /// No description provided for @numberError.
  ///
  /// In en, this message translates to:
  /// **'Enter a number between {min} and {max}.'**
  String numberError(Object min, Object max);

  /// No description provided for @staffNew.
  ///
  /// In en, this message translates to:
  /// **'New Admin'**
  String get staffNew;

  /// No description provided for @staffName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get staffName;

  /// No description provided for @staffNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter the full name.'**
  String get staffNameError;

  /// No description provided for @staffTemplate.
  ///
  /// In en, this message translates to:
  /// **'Start from a template'**
  String get staffTemplate;

  /// No description provided for @templateLabel.
  ///
  /// In en, this message translates to:
  /// **'{template, select, moderator{Moderator} support{Support} finance{Finance} custom{Custom} other{Template}}'**
  String templateLabel(String template);

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// No description provided for @permissionsNote.
  ///
  /// In en, this message translates to:
  /// **'Grant exactly what this person needs, per feature and per action.'**
  String get permissionsNote;

  /// No description provided for @staffDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable account'**
  String get staffDisable;

  /// No description provided for @staffDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get staffDisabled;

  /// No description provided for @staffDisableNote.
  ///
  /// In en, this message translates to:
  /// **'Disabling revokes this person\'s sessions at once.'**
  String get staffDisableNote;

  /// No description provided for @staffSaved.
  ///
  /// In en, this message translates to:
  /// **'Staff account saved.'**
  String get staffSaved;

  /// No description provided for @superAdminNote.
  ///
  /// In en, this message translates to:
  /// **'There are exactly two Super Admin accounts. A third cannot be created.'**
  String get superAdminNote;

  /// No description provided for @auditSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by staff, action or target'**
  String get auditSearch;

  /// No description provided for @auditEmpty.
  ///
  /// In en, this message translates to:
  /// **'No audit entries match.'**
  String get auditEmpty;

  /// No description provided for @auditLine.
  ///
  /// In en, this message translates to:
  /// **'{staff}  ·  {date}'**
  String auditLine(Object staff, Object date);

  /// No description provided for @auditReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String auditReason(Object reason);

  /// No description provided for @auditBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get auditBefore;

  /// No description provided for @auditAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get auditAfter;

  /// No description provided for @auditNote.
  ///
  /// In en, this message translates to:
  /// **'The audit log cannot be edited or deleted.'**
  String get auditNote;

  /// No description provided for @faqNew.
  ///
  /// In en, this message translates to:
  /// **'New article'**
  String get faqNew;

  /// No description provided for @faqQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get faqQuestion;

  /// No description provided for @faqAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get faqAnswer;

  /// No description provided for @faqCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get faqCategory;

  /// No description provided for @faqPublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get faqPublished;

  /// No description provided for @faqDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get faqDraft;

  /// No description provided for @faqSaved.
  ///
  /// In en, this message translates to:
  /// **'Article saved. It appears in the app within a minute.'**
  String get faqSaved;

  /// No description provided for @faqEmpty.
  ///
  /// In en, this message translates to:
  /// **'No articles yet.'**
  String get faqEmpty;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get fieldRequired;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this permanently?'**
  String get deleteConfirm;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted.'**
  String get deleted;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change your password'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Your account has a temporary password. Choose a new one to continue.'**
  String get changePasswordBody;

  /// No description provided for @changePasswordAction.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePasswordAction;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @repeatPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat new password'**
  String get repeatPassword;

  /// No description provided for @passwordRule.
  ///
  /// In en, this message translates to:
  /// **'At least 12 characters, and not your email.'**
  String get passwordRule;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 12 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Other sessions were signed out.'**
  String get passwordChanged;

  /// No description provided for @storeProducts.
  ///
  /// In en, this message translates to:
  /// **'Store products'**
  String get storeProducts;

  /// No description provided for @playProductId.
  ///
  /// In en, this message translates to:
  /// **'Google Play product ID'**
  String get playProductId;

  /// No description provided for @razorpayPlanId.
  ///
  /// In en, this message translates to:
  /// **'Razorpay plan ID (auto-renew)'**
  String get razorpayPlanId;

  /// No description provided for @notSetUp.
  ///
  /// In en, this message translates to:
  /// **'Not set up'**
  String get notSetUp;

  /// No description provided for @providersSaved.
  ///
  /// In en, this message translates to:
  /// **'Store products saved'**
  String get providersSaved;

  /// No description provided for @providerIdError.
  ///
  /// In en, this message translates to:
  /// **'Use letters, digits, dots, dashes or underscores.'**
  String get providerIdError;

  /// No description provided for @markPlaySynced.
  ///
  /// In en, this message translates to:
  /// **'Mark Play price updated'**
  String get markPlaySynced;

  /// No description provided for @markPlaySyncedNote.
  ///
  /// In en, this message translates to:
  /// **'Change the price in the Play Console first, then mark it here.'**
  String get markPlaySyncedNote;

  /// No description provided for @playSyncedSaved.
  ///
  /// In en, this message translates to:
  /// **'Marked as matching Google Play'**
  String get playSyncedSaved;

  /// No description provided for @planInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive until priced'**
  String get planInactive;

  /// No description provided for @contentFaq.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get contentFaq;

  /// No description provided for @contentLegal.
  ///
  /// In en, this message translates to:
  /// **'Legal documents'**
  String get contentLegal;

  /// No description provided for @contentWords.
  ///
  /// In en, this message translates to:
  /// **'Word lists'**
  String get contentWords;

  /// No description provided for @contentLocalities.
  ///
  /// In en, this message translates to:
  /// **'Localities'**
  String get contentLocalities;

  /// No description provided for @contentReasonCodes.
  ///
  /// In en, this message translates to:
  /// **'Reason codes'**
  String get contentReasonCodes;

  /// No description provided for @reasonNew.
  ///
  /// In en, this message translates to:
  /// **'New reason code'**
  String get reasonNew;

  /// No description provided for @reasonCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Letters and digits, such as saleOrRera. It cannot be changed later.'**
  String get reasonCodeHint;

  /// No description provided for @reasonCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Start with a letter and use only letters and digits (at most 40).'**
  String get reasonCodeInvalid;

  /// No description provided for @reasonCodeTaken.
  ///
  /// In en, this message translates to:
  /// **'This code already exists.'**
  String get reasonCodeTaken;

  /// No description provided for @reasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Label shown to the publisher'**
  String get reasonLabel;

  /// No description provided for @reasonDecision.
  ///
  /// In en, this message translates to:
  /// **'Used for'**
  String get reasonDecision;

  /// No description provided for @reasonActive.
  ///
  /// In en, this message translates to:
  /// **'Offered to moderators'**
  String get reasonActive;

  /// No description provided for @reasonInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get reasonInactive;

  /// No description provided for @reasonSaved.
  ///
  /// In en, this message translates to:
  /// **'Reason codes saved'**
  String get reasonSaved;

  /// No description provided for @reasonEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reason codes yet.'**
  String get reasonEmpty;

  /// No description provided for @moderationListings.
  ///
  /// In en, this message translates to:
  /// **'Listings'**
  String get moderationListings;

  /// No description provided for @moderationReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get moderationReports;

  /// No description provided for @moderationReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get moderationReviews;

  /// No description provided for @reportsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No open reports'**
  String get reportsEmptyTitle;

  /// No description provided for @reportsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Reports from users appear here.'**
  String get reportsEmptyBody;

  /// No description provided for @reportUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Hidden until you decide'**
  String get reportUnderReview;

  /// No description provided for @reportTargetListing.
  ///
  /// In en, this message translates to:
  /// **'Listing'**
  String get reportTargetListing;

  /// No description provided for @reportTargetReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reportTargetReview;

  /// No description provided for @reportReporters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reporter} other{{count} reporters}}'**
  String reportReporters(int count);

  /// No description provided for @reportReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, fake{Fake} rented{Already rented} wrongDetails{Wrong details} wrongLocation{Wrong location} duplicate{Duplicate} offensive{Offensive} brokerNotDisclosed{Broker not disclosed} discriminatoryRule{Discriminatory rule} other{Other}}'**
  String reportReasonLabel(String reason);

  /// No description provided for @reportDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get reportDismiss;

  /// No description provided for @reportTakeAction.
  ///
  /// In en, this message translates to:
  /// **'Take action'**
  String get reportTakeAction;

  /// No description provided for @reportDismissConfirm.
  ///
  /// In en, this message translates to:
  /// **'No breach found. The item is shown again and every reporter is told.'**
  String get reportDismissConfirm;

  /// No description provided for @reportActionReviewConfirm.
  ///
  /// In en, this message translates to:
  /// **'The review stays hidden and every reporter is told.'**
  String get reportActionReviewConfirm;

  /// No description provided for @reportActionListingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject this listing'**
  String get reportActionListingTitle;

  /// No description provided for @reportMessage.
  ///
  /// In en, this message translates to:
  /// **'Message to the publisher (optional)'**
  String get reportMessage;

  /// No description provided for @reportDecided.
  ///
  /// In en, this message translates to:
  /// **'Decision saved; reporters told'**
  String get reportDecided;

  /// No description provided for @reviewsFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'{filter, select, attention{Needs attention} hidden{Hidden} visible{Visible} other{All}}'**
  String reviewsFilterLabel(String filter);

  /// No description provided for @reviewsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by listing or review text'**
  String get reviewsSearch;

  /// No description provided for @reviewsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reviews here.'**
  String get reviewsEmpty;

  /// No description provided for @reviewStateLabel.
  ///
  /// In en, this message translates to:
  /// **'{state, select, visible{Visible} flagged{Flagged} hidden{Hidden} other{Unknown}}'**
  String reviewStateLabel(String state);

  /// No description provided for @reviewHide.
  ///
  /// In en, this message translates to:
  /// **'Hide review'**
  String get reviewHide;

  /// No description provided for @reviewShow.
  ///
  /// In en, this message translates to:
  /// **'Show review'**
  String get reviewShow;

  /// No description provided for @replyHide.
  ///
  /// In en, this message translates to:
  /// **'Hide reply'**
  String get replyHide;

  /// No description provided for @replyShow.
  ///
  /// In en, this message translates to:
  /// **'Show reply'**
  String get replyShow;

  /// No description provided for @reviewReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (kept in the audit log)'**
  String get reviewReason;

  /// No description provided for @reviewUpdated.
  ///
  /// In en, this message translates to:
  /// **'Review updated'**
  String get reviewUpdated;

  /// No description provided for @reviewReplyLabel.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reviewReplyLabel;

  /// No description provided for @gapsTitle.
  ///
  /// In en, this message translates to:
  /// **'Searches with no results'**
  String get gapsTitle;

  /// No description provided for @gapsNote.
  ///
  /// In en, this message translates to:
  /// **'Places people searched where nothing was found. Add localities and aliases for them.'**
  String get gapsNote;

  /// No description provided for @gapsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No empty searches'**
  String get gapsEmptyTitle;

  /// No description provided for @gapsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Every searched place found homes in this period.'**
  String get gapsEmptyBody;

  /// No description provided for @gapsDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Last day} other{Last {days} days}}'**
  String gapsDays(int days);

  /// No description provided for @gapsLine.
  ///
  /// In en, this message translates to:
  /// **'{zero} of {searches} searches found nothing'**
  String gapsLine(Object zero, Object searches);

  /// No description provided for @gapsFiltered.
  ///
  /// In en, this message translates to:
  /// **'{count} of them with filters applied'**
  String gapsFiltered(Object count);

  /// No description provided for @trafficTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked scraping'**
  String get trafficTitle;

  /// No description provided for @trafficNote.
  ///
  /// In en, this message translates to:
  /// **'Accounts, devices and networks blocked for reading listings too fast in the last 30 days. Devices and networks are anonymous.'**
  String get trafficNote;

  /// No description provided for @trafficEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No blocks'**
  String get trafficEmptyTitle;

  /// No description provided for @trafficEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'No one was blocked in the last 30 days.'**
  String get trafficEmptyBody;

  /// No description provided for @trafficKind.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, account{Account} device{Device} network{Network} other{Other}}'**
  String trafficKind(String kind);

  /// No description provided for @trafficBlocks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Blocked once} other{Blocked {count} times}}'**
  String trafficBlocks(int count);

  /// No description provided for @trafficEndpoint.
  ///
  /// In en, this message translates to:
  /// **'{endpoint, select, search{Search} details{Listing details} other{Other}}'**
  String trafficEndpoint(String endpoint);

  /// No description provided for @trafficLast.
  ///
  /// In en, this message translates to:
  /// **'Last {when}'**
  String trafficLast(Object when);

  /// No description provided for @contentTicketCategories.
  ///
  /// In en, this message translates to:
  /// **'Ticket categories'**
  String get contentTicketCategories;

  /// No description provided for @ticketCatNew.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get ticketCatNew;

  /// No description provided for @ticketCatCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get ticketCatCode;

  /// No description provided for @ticketCatCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Letters and digits starting with a small letter, such as billingQuestion. It cannot be changed later.'**
  String get ticketCatCodeHint;

  /// No description provided for @ticketCatCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Start with a small letter and use only letters and digits (at most 40).'**
  String get ticketCatCodeInvalid;

  /// No description provided for @ticketCatLabel.
  ///
  /// In en, this message translates to:
  /// **'Label shown in the app'**
  String get ticketCatLabel;

  /// No description provided for @ticketCatActive.
  ///
  /// In en, this message translates to:
  /// **'Offered in the app'**
  String get ticketCatActive;

  /// No description provided for @ticketCatOtherFixed.
  ///
  /// In en, this message translates to:
  /// **'Always offered: emailed tickets use it.'**
  String get ticketCatOtherFixed;

  /// No description provided for @ticketCatSaved.
  ///
  /// In en, this message translates to:
  /// **'Categories saved'**
  String get ticketCatSaved;

  /// No description provided for @ticketCatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No categories yet.'**
  String get ticketCatEmpty;

  /// No description provided for @legalEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing published yet. The app and website show these pages once published.'**
  String get legalEmpty;

  /// No description provided for @legalPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish new version'**
  String get legalPublish;

  /// No description provided for @legalVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}, published {date}'**
  String legalVersion(Object version, Object date);

  /// No description provided for @legalTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'{type, select, terms{Terms of use} privacy{Privacy notice} refund{Refund policy} other{Document}}'**
  String legalTypeLabel(String type);

  /// No description provided for @legalTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get legalTitle;

  /// No description provided for @legalMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material change: every user must accept it again'**
  String get legalMaterial;

  /// No description provided for @legalSectionHeading.
  ///
  /// In en, this message translates to:
  /// **'Section heading'**
  String get legalSectionHeading;

  /// No description provided for @legalSectionBody.
  ///
  /// In en, this message translates to:
  /// **'Section text'**
  String get legalSectionBody;

  /// No description provided for @legalAddSection.
  ///
  /// In en, this message translates to:
  /// **'Add section'**
  String get legalAddSection;

  /// No description provided for @legalRemoveSection.
  ///
  /// In en, this message translates to:
  /// **'Remove section'**
  String get legalRemoveSection;

  /// No description provided for @legalPublished.
  ///
  /// In en, this message translates to:
  /// **'New version published'**
  String get legalPublished;

  /// No description provided for @legalReviewNote.
  ///
  /// In en, this message translates to:
  /// **'Publish only text approved by your legal adviser. Versions are kept and never edited.'**
  String get legalReviewNote;

  /// No description provided for @legalSections.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 section} other{{count} sections}}'**
  String legalSections(int count);

  /// No description provided for @wordsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked phrases (listings)'**
  String get wordsBlocked;

  /// No description provided for @wordsAbusive.
  ///
  /// In en, this message translates to:
  /// **'Abusive words (reviews and replies)'**
  String get wordsAbusive;

  /// No description provided for @wordsHint.
  ///
  /// In en, this message translates to:
  /// **'One phrase per line'**
  String get wordsHint;

  /// No description provided for @wordsSaved.
  ///
  /// In en, this message translates to:
  /// **'List saved'**
  String get wordsSaved;

  /// No description provided for @wordsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No phrases} =1{1 phrase} other{{count} phrases}}'**
  String wordsCount(int count);

  /// No description provided for @localitySearch.
  ///
  /// In en, this message translates to:
  /// **'Search by name, city or PIN code'**
  String get localitySearch;

  /// No description provided for @localityNew.
  ///
  /// In en, this message translates to:
  /// **'New locality'**
  String get localityNew;

  /// No description provided for @localityName.
  ///
  /// In en, this message translates to:
  /// **'Locality name'**
  String get localityName;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @state.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// No description provided for @district.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get district;

  /// No description provided for @pincodesLabel.
  ///
  /// In en, this message translates to:
  /// **'PIN codes, separated by commas'**
  String get pincodesLabel;

  /// No description provided for @pincodesError.
  ///
  /// In en, this message translates to:
  /// **'Each PIN code must be 6 digits and not start with 0.'**
  String get pincodesError;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude of the centre'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude of the centre'**
  String get longitude;

  /// No description provided for @coordError.
  ///
  /// In en, this message translates to:
  /// **'Enter a point in India.'**
  String get coordError;

  /// No description provided for @aliasesHint.
  ///
  /// In en, this message translates to:
  /// **'Aliases, one per line (old names, short names, landmarks)'**
  String get aliasesHint;

  /// No description provided for @localitySaved.
  ///
  /// In en, this message translates to:
  /// **'Locality saved. Search suggestions update within seconds.'**
  String get localitySaved;

  /// No description provided for @localityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No localities found.'**
  String get localityEmpty;

  /// No description provided for @localityLine.
  ///
  /// In en, this message translates to:
  /// **'{city}, {state} - {pincodes}'**
  String localityLine(Object city, Object state, Object pincodes);

  /// No description provided for @costsTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly costs'**
  String get costsTitle;

  /// No description provided for @costsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get costsOpen;

  /// No description provided for @costsNote.
  ///
  /// In en, this message translates to:
  /// **'Enter each provider\'s cost from its invoice. Usage beside each line is measured by BricksMela.'**
  String get costsNote;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @costTotal.
  ///
  /// In en, this message translates to:
  /// **'Total this month'**
  String get costTotal;

  /// No description provided for @costPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get costPrevious;

  /// No description provided for @costLines.
  ///
  /// In en, this message translates to:
  /// **'Costs by provider'**
  String get costLines;

  /// No description provided for @costNotEntered.
  ///
  /// In en, this message translates to:
  /// **'Not entered'**
  String get costNotEntered;

  /// No description provided for @costAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount from the invoice'**
  String get costAmount;

  /// No description provided for @costNote.
  ///
  /// In en, this message translates to:
  /// **'Note (invoice number)'**
  String get costNote;

  /// No description provided for @costClear.
  ///
  /// In en, this message translates to:
  /// **'Clear this cost'**
  String get costClear;

  /// No description provided for @costSaved.
  ///
  /// In en, this message translates to:
  /// **'Cost saved.'**
  String get costSaved;

  /// No description provided for @costItemLabel.
  ///
  /// In en, this message translates to:
  /// **'{item, select, vps{VPS} r2{Cloudflare R2} zeptomail{ZeptoMail} firebase{Firebase} metaWhatsapp{Meta WhatsApp} razorpayFees{Razorpay fees} cashfreeFees{Cashfree fees} googleFees{Google Play fees} msg91{MSG91} setu{Setu} other{Other}}'**
  String costItemLabel(String item);

  /// No description provided for @measureStorage.
  ///
  /// In en, this message translates to:
  /// **'{photos} photos, {gb} GB'**
  String measureStorage(Object photos, Object gb);

  /// No description provided for @measureEmails.
  ///
  /// In en, this message translates to:
  /// **'{count} emails sent'**
  String measureEmails(Object count);

  /// No description provided for @measurePushes.
  ///
  /// In en, this message translates to:
  /// **'{count} pushes sent'**
  String measurePushes(Object count);

  /// No description provided for @measureWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'{codes} codes, {messages} messages'**
  String measureWhatsApp(Object codes, Object messages);

  /// No description provided for @measureSms.
  ///
  /// In en, this message translates to:
  /// **'{codes} codes, {messages} messages'**
  String measureSms(Object codes, Object messages);

  /// No description provided for @measureKyc.
  ///
  /// In en, this message translates to:
  /// **'{count} verifications started'**
  String measureKyc(Object count);

  /// No description provided for @measurePayments.
  ///
  /// In en, this message translates to:
  /// **'{count} payments, {amount}'**
  String measurePayments(Object count, Object amount);

  /// No description provided for @duplicateReason.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, address{Same address} location{Same spot, same type} photo{Same photo} name{Same name} other{Similar}}'**
  String duplicateReason(String reason);

  /// No description provided for @duplicateSamePublisher.
  ///
  /// In en, this message translates to:
  /// **'Same publisher'**
  String get duplicateSamePublisher;

  /// No description provided for @duplicateConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed: same property'**
  String get duplicateConfirmed;

  /// No description provided for @duplicateSame.
  ///
  /// In en, this message translates to:
  /// **'Same property'**
  String get duplicateSame;

  /// No description provided for @duplicateSeparate.
  ///
  /// In en, this message translates to:
  /// **'Separate'**
  String get duplicateSeparate;

  /// No description provided for @duplicateConfirmedToast.
  ///
  /// In en, this message translates to:
  /// **'Confirmed. Search shows one card with \"Also listed by\".'**
  String get duplicateConfirmedToast;

  /// No description provided for @duplicateSeparated.
  ///
  /// In en, this message translates to:
  /// **'Separated. Both listings show on their own again.'**
  String get duplicateSeparated;

  /// No description provided for @documentsSent.
  ///
  /// In en, this message translates to:
  /// **'Documents sent by the publisher'**
  String get documentsSent;

  /// No description provided for @documentItem.
  ///
  /// In en, this message translates to:
  /// **'Document {number}'**
  String documentItem(Object number);

  /// No description provided for @documentsPrivate.
  ///
  /// In en, this message translates to:
  /// **'Links work for 10 minutes. Documents are deleted 30 days after your decision.'**
  String get documentsPrivate;

  /// No description provided for @contentPlaces.
  ///
  /// In en, this message translates to:
  /// **'Typed places'**
  String get contentPlaces;

  /// No description provided for @placesHelp.
  ///
  /// In en, this message translates to:
  /// **'Nearby places publishers typed that are not in the place list. Add real ones in Localities, then mark them added.'**
  String get placesHelp;

  /// No description provided for @placesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to curate'**
  String get placesEmpty;

  /// No description provided for @placesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Places typed by publishers will appear here.'**
  String get placesEmptyBody;

  /// No description provided for @placeListings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Typed in 1 listing} other{Typed in {count} listings}}'**
  String placeListings(int count);

  /// No description provided for @placeAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to the list'**
  String get placeAdded;

  /// No description provided for @placeDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get placeDismiss;

  /// No description provided for @placeAddedToast.
  ///
  /// In en, this message translates to:
  /// **'Marked as added'**
  String get placeAddedToast;

  /// No description provided for @placeDismissedToast.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get placeDismissedToast;

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFoundTitle;

  /// No description provided for @notFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This address is not part of the staff panel. It may be mistyped or out of date.'**
  String get notFoundBody;

  /// No description provided for @openPanel.
  ///
  /// In en, this message translates to:
  /// **'Open the panel'**
  String get openPanel;
}

class _AdminL10nDelegate extends LocalizationsDelegate<AdminL10n> {
  const _AdminL10nDelegate();

  @override
  Future<AdminL10n> load(Locale locale) {
    return SynchronousFuture<AdminL10n>(lookupAdminL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AdminL10nDelegate old) => false;
}

AdminL10n lookupAdminL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AdminL10nEn();
  }

  throw FlutterError(
    'AdminL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
