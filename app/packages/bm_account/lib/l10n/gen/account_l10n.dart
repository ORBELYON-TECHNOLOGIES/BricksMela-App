import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'account_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AccountL10n
/// returned by `AccountL10n.of(context)`.
///
/// Applications need to include `AccountL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/account_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AccountL10n.localizationsDelegates,
///   supportedLocales: AccountL10n.supportedLocales,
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
/// be consistent with the languages listed in the AccountL10n.supportedLocales
/// property.
abstract class AccountL10n {
  AccountL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AccountL10n of(BuildContext context) {
    return Localizations.of<AccountL10n>(context, AccountL10n)!;
  }

  static const LocalizationsDelegate<AccountL10n> delegate = _AccountL10nDelegate();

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

  /// No description provided for @guestTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to BricksMela'**
  String get guestTitle;

  /// No description provided for @guestBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save homes, unlock listings and post your own.'**
  String get guestBody;

  /// No description provided for @sectionPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan and payments'**
  String get sectionPlan;

  /// No description provided for @subscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscription;

  /// No description provided for @subscriptionActive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left} other{{count} days left}}'**
  String subscriptionActive(int count);

  /// No description provided for @subscriptionNone.
  ///
  /// In en, this message translates to:
  /// **'No active plan'**
  String get subscriptionNone;

  /// No description provided for @subscriptionWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your first live listing'**
  String get subscriptionWaiting;

  /// No description provided for @invoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoices;

  /// No description provided for @roommateListings.
  ///
  /// In en, this message translates to:
  /// **'My roommate listings'**
  String get roommateListings;

  /// No description provided for @savedSearches.
  ///
  /// In en, this message translates to:
  /// **'Saved searches'**
  String get savedSearches;

  /// No description provided for @sectionSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get sectionSettings;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @haptics.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get haptics;

  /// No description provided for @hapticsHint.
  ///
  /// In en, this message translates to:
  /// **'Subtle vibration on save, filter and success.'**
  String get hapticsHint;

  /// No description provided for @sectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Help and legal'**
  String get sectionHelp;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get help;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get terms;

  /// No description provided for @privacyNotice.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get privacyNotice;

  /// No description provided for @refundPolicy.
  ///
  /// In en, this message translates to:
  /// **'Refund policy'**
  String get refundPolicy;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy and your data'**
  String get privacy;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutAll.
  ///
  /// In en, this message translates to:
  /// **'Sign out of all devices'**
  String get signOutAll;

  /// No description provided for @signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutTitle;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again on this device.'**
  String get signOutBody;

  /// No description provided for @signOutAllBody.
  ///
  /// In en, this message translates to:
  /// **'You will be signed out on every device, including this one.'**
  String get signOutAllBody;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'BricksMela {version}'**
  String version(Object version);

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get name;

  /// No description provided for @nameNote.
  ///
  /// In en, this message translates to:
  /// **'Used for the signature on your declarations. Earlier declarations keep the earlier name.'**
  String get nameNote;

  /// No description provided for @changeName.
  ///
  /// In en, this message translates to:
  /// **'Change name'**
  String get changeName;

  /// No description provided for @nameChanged.
  ///
  /// In en, this message translates to:
  /// **'Your name has been changed.'**
  String get nameChanged;

  /// No description provided for @nameError.
  ///
  /// In en, this message translates to:
  /// **'Enter your first and last name.'**
  String get nameError;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get email;

  /// No description provided for @changeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get changeEmail;

  /// No description provided for @newEmail.
  ///
  /// In en, this message translates to:
  /// **'New email address'**
  String get newEmail;

  /// No description provided for @emailError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get emailError;

  /// No description provided for @emailChangeBody.
  ///
  /// In en, this message translates to:
  /// **'We will send one code to your current email and one to the new email. Other devices are signed out.'**
  String get emailChangeBody;

  /// No description provided for @codeOld.
  ///
  /// In en, this message translates to:
  /// **'Code sent to {email}'**
  String codeOld(Object email);

  /// No description provided for @codeNew.
  ///
  /// In en, this message translates to:
  /// **'Code sent to {email}'**
  String codeNew(Object email);

  /// No description provided for @emailChanged.
  ///
  /// In en, this message translates to:
  /// **'Your email has been changed.'**
  String get emailChanged;

  /// No description provided for @codeSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}. It is valid for 10 minutes.'**
  String codeSent(Object email);

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @roleFixed.
  ///
  /// In en, this message translates to:
  /// **'Your role is fixed and cannot be changed.'**
  String get roleFixed;

  /// No description provided for @memberSince.
  ///
  /// In en, this message translates to:
  /// **'On BricksMela since {date}'**
  String memberSince(Object date);

  /// No description provided for @whatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp number'**
  String get whatsapp;

  /// No description provided for @whatsappNone.
  ///
  /// In en, this message translates to:
  /// **'Not verified yet'**
  String get whatsappNone;

  /// No description provided for @whatsappVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get whatsappVerified;

  /// No description provided for @whatsappVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify number'**
  String get whatsappVerify;

  /// No description provided for @whatsappChange.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get whatsappChange;

  /// No description provided for @callingNumber.
  ///
  /// In en, this message translates to:
  /// **'Calling number'**
  String get callingNumber;

  /// No description provided for @callingNumberNone.
  ///
  /// In en, this message translates to:
  /// **'Calls go to your WhatsApp number'**
  String get callingNumberNone;

  /// No description provided for @callingNumberAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get callingNumberAdd;

  /// No description provided for @callingNumberRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get callingNumberRemove;

  /// No description provided for @callingNumberRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove your calling number?'**
  String get callingNumberRemoveTitle;

  /// No description provided for @callingNumberRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Calls will go to your WhatsApp number again.'**
  String get callingNumberRemoveBody;

  /// No description provided for @suspendedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is suspended'**
  String get suspendedTitle;

  /// No description provided for @suspendedUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {date}. Reason: {reason}'**
  String suspendedUntil(Object date, Object reason);

  /// No description provided for @suspendedOpen.
  ///
  /// In en, this message translates to:
  /// **'Until it is resolved. Reason: {reason}'**
  String suspendedOpen(Object reason);

  /// No description provided for @appeal.
  ///
  /// In en, this message translates to:
  /// **'Appeal through a support ticket'**
  String get appeal;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @pushSection.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get pushSection;

  /// No description provided for @pushNote.
  ///
  /// In en, this message translates to:
  /// **'Security, sign-in codes and payment messages are always sent.'**
  String get pushNote;

  /// No description provided for @quietHours.
  ///
  /// In en, this message translates to:
  /// **'Alerts and offers are held between 10 pm and 8 am IST and sent at 8 am.'**
  String get quietHours;

  /// No description provided for @promoSection.
  ///
  /// In en, this message translates to:
  /// **'Offers and news'**
  String get promoSection;

  /// No description provided for @promoTitle.
  ///
  /// In en, this message translates to:
  /// **'Promotional notifications'**
  String get promoTitle;

  /// No description provided for @promoBody.
  ///
  /// In en, this message translates to:
  /// **'Offers, promo codes and new features. Off unless you choose it; turn it off any time.'**
  String get promoBody;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help and support'**
  String get helpTitle;

  /// No description provided for @faqSearch.
  ///
  /// In en, this message translates to:
  /// **'Search help articles'**
  String get faqSearch;

  /// No description provided for @faqEmpty.
  ///
  /// In en, this message translates to:
  /// **'No article matches your search.'**
  String get faqEmpty;

  /// No description provided for @contactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get contactSupport;

  /// No description provided for @myTickets.
  ///
  /// In en, this message translates to:
  /// **'My tickets'**
  String get myTickets;

  /// No description provided for @newTicket.
  ///
  /// In en, this message translates to:
  /// **'Open a ticket'**
  String get newTicket;

  /// No description provided for @ticketCategory.
  ///
  /// In en, this message translates to:
  /// **'What is it about?'**
  String get ticketCategory;

  /// No description provided for @ticketMessage.
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get ticketMessage;

  /// No description provided for @ticketMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem. Do not share passwords or card details.'**
  String get ticketMessageHint;

  /// No description provided for @ticketSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get ticketSend;

  /// No description provided for @ticketSent.
  ///
  /// In en, this message translates to:
  /// **'Ticket {id} opened. We aim to reply within 24 hours.'**
  String ticketSent(Object id);

  /// No description provided for @ticketsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No tickets yet'**
  String get ticketsEmptyTitle;

  /// No description provided for @ticketsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Open a ticket and our team will reply here and by notification.'**
  String get ticketsEmptyBody;

  /// No description provided for @ticketTitle.
  ///
  /// In en, this message translates to:
  /// **'Ticket {id}'**
  String ticketTitle(Object id);

  /// No description provided for @ticketOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened {date}'**
  String ticketOpened(Object date);

  /// No description provided for @ticketReply.
  ///
  /// In en, this message translates to:
  /// **'Write a reply'**
  String get ticketReply;

  /// No description provided for @ticketClosed.
  ///
  /// In en, this message translates to:
  /// **'This ticket is closed. Open a new ticket if you still need help.'**
  String get ticketClosed;

  /// No description provided for @ticketReopenNote.
  ///
  /// In en, this message translates to:
  /// **'Replying reopens this ticket.'**
  String get ticketReopenNote;

  /// No description provided for @fromSupport.
  ///
  /// In en, this message translates to:
  /// **'BricksMela support'**
  String get fromSupport;

  /// No description provided for @fromYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get fromYou;

  /// No description provided for @emailSupport.
  ///
  /// In en, this message translates to:
  /// **'Email {email}'**
  String emailSupport(Object email);

  /// No description provided for @grievance.
  ///
  /// In en, this message translates to:
  /// **'Grievance officer'**
  String get grievance;

  /// No description provided for @firstReply.
  ///
  /// In en, this message translates to:
  /// **'First reply target: 24 hours, every day.'**
  String get firstReply;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy and your data'**
  String get privacyTitle;

  /// No description provided for @downloadData.
  ///
  /// In en, this message translates to:
  /// **'Download my data'**
  String get downloadData;

  /// No description provided for @downloadBody.
  ///
  /// In en, this message translates to:
  /// **'We prepare a ZIP of JSON files and a readable PDF summary of your profile, listings, leads, favourites, orders and reviews, and email you a link valid for 7 days.'**
  String get downloadBody;

  /// No description provided for @downloadRequest.
  ///
  /// In en, this message translates to:
  /// **'Request my data'**
  String get downloadRequest;

  /// No description provided for @downloadRequested.
  ///
  /// In en, this message translates to:
  /// **'We are preparing your data. A link will be emailed to you.'**
  String get downloadRequested;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteBody.
  ///
  /// In en, this message translates to:
  /// **'Deleting your account is permanent.'**
  String get deleteBody;

  /// No description provided for @deletePoint1.
  ///
  /// In en, this message translates to:
  /// **'Auto-renew is cancelled. No refund is given for an active plan.'**
  String get deletePoint1;

  /// No description provided for @deletePoint2.
  ///
  /// In en, this message translates to:
  /// **'Your listings and photos are deleted.'**
  String get deletePoint2;

  /// No description provided for @deletePoint3.
  ///
  /// In en, this message translates to:
  /// **'Your personal data is deleted or anonymised within 30 days.'**
  String get deletePoint3;

  /// No description provided for @deletePoint4.
  ///
  /// In en, this message translates to:
  /// **'Payment, invoice, declaration and audit records are kept only as long as the law requires.'**
  String get deletePoint4;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone. We will email you a code to confirm.'**
  String get deleteConfirmBody;

  /// No description provided for @deleteContinue.
  ///
  /// In en, this message translates to:
  /// **'Email me a code'**
  String get deleteContinue;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Your account has been deleted.'**
  String get deleted;

  /// No description provided for @legalVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}, published {date}'**
  String legalVersion(Object version, Object date);

  /// No description provided for @idVerification.
  ///
  /// In en, this message translates to:
  /// **'ID verification'**
  String get idVerification;

  /// No description provided for @idVerifiedStatus.
  ///
  /// In en, this message translates to:
  /// **'Verified ID'**
  String get idVerifiedStatus;

  /// No description provided for @idNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get idNotVerified;

  /// No description provided for @idVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get idVerify;

  /// No description provided for @kycTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your ID with DigiLocker'**
  String get kycTitle;

  /// No description provided for @kycBody.
  ///
  /// In en, this message translates to:
  /// **'Verify your Aadhaar through DigiLocker to earn the Verified ID badge. We keep only the result and the last 4 digits, and our access to your DigiLocker ends straight away.'**
  String get kycBody;

  /// No description provided for @kycOpen.
  ///
  /// In en, this message translates to:
  /// **'Open DigiLocker'**
  String get kycOpen;

  /// No description provided for @kycOpenAgain.
  ///
  /// In en, this message translates to:
  /// **'Open DigiLocker again'**
  String get kycOpenAgain;

  /// No description provided for @kycDone.
  ///
  /// In en, this message translates to:
  /// **'I have finished in DigiLocker'**
  String get kycDone;

  /// No description provided for @kycPending.
  ///
  /// In en, this message translates to:
  /// **'DigiLocker has not confirmed yet. Finish there, then tap again.'**
  String get kycPending;

  /// No description provided for @kycVerified.
  ///
  /// In en, this message translates to:
  /// **'Your ID is verified.'**
  String get kycVerified;

  /// No description provided for @kycNameMismatch.
  ///
  /// In en, this message translates to:
  /// **'The name on your Aadhaar does not match your account name. Change your name in your profile, then verify again.'**
  String get kycNameMismatch;

  /// No description provided for @kycFailed.
  ///
  /// In en, this message translates to:
  /// **'The verification did not complete. Please try again.'**
  String get kycFailed;

  /// No description provided for @kycCannotOpen.
  ///
  /// In en, this message translates to:
  /// **'DigiLocker could not be opened on this device.'**
  String get kycCannotOpen;
}

class _AccountL10nDelegate extends LocalizationsDelegate<AccountL10n> {
  const _AccountL10nDelegate();

  @override
  Future<AccountL10n> load(Locale locale) {
    return SynchronousFuture<AccountL10n>(lookupAccountL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AccountL10nDelegate old) => false;
}

AccountL10n lookupAccountL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AccountL10nEn();
  }

  throw FlutterError(
    'AccountL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
