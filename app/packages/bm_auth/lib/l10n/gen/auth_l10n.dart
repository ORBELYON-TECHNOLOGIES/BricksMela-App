import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'auth_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AuthL10n
/// returned by `AuthL10n.of(context)`.
///
/// Applications need to include `AuthL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/auth_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AuthL10n.localizationsDelegates,
///   supportedLocales: AuthL10n.supportedLocales,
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
/// be consistent with the languages listed in the AuthL10n.supportedLocales
/// property.
abstract class AuthL10n {
  AuthL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AuthL10n of(BuildContext context) {
    return Localizations.of<AuthL10n>(context, AuthL10n)!;
  }

  static const LocalizationsDelegate<AuthL10n> delegate = _AuthL10nDelegate();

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

  /// No description provided for @intro1Title.
  ///
  /// In en, this message translates to:
  /// **'Homes to rent, all across India'**
  String get intro1Title;

  /// No description provided for @intro1Body.
  ///
  /// In en, this message translates to:
  /// **'Houses, villas, flats, PGs, hostels and rooms. Rent only: never for sale.'**
  String get intro1Body;

  /// No description provided for @intro2Title.
  ///
  /// In en, this message translates to:
  /// **'Search free. Unlock everything with one plan.'**
  String get intro2Title;

  /// No description provided for @intro2Body.
  ///
  /// In en, this message translates to:
  /// **'See a free preview of every home. A tenant plan opens all photos, details, the address and the owner\'s number.'**
  String get intro2Body;

  /// No description provided for @intro3Title.
  ///
  /// In en, this message translates to:
  /// **'Honest, verified, respectful'**
  String get intro3Title;

  /// No description provided for @intro3Body.
  ///
  /// In en, this message translates to:
  /// **'Signed declarations, WhatsApp-verified numbers and real reviews. No commission and no fake urgency.'**
  String get intro3Body;

  /// No description provided for @introSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get introSkip;

  /// No description provided for @introNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get introNext;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get getStarted;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get haveAccount;

  /// No description provided for @browseAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Browse as a guest'**
  String get browseAsGuest;

  /// No description provided for @roleTitle.
  ///
  /// In en, this message translates to:
  /// **'How will you use BricksMela?'**
  String get roleTitle;

  /// No description provided for @roleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose one. The app adapts to your role.'**
  String get roleSubtitle;

  /// No description provided for @roleOwnerBody.
  ///
  /// In en, this message translates to:
  /// **'I own a property and want to rent it out.'**
  String get roleOwnerBody;

  /// No description provided for @roleBrokerBody.
  ///
  /// In en, this message translates to:
  /// **'I list properties for owners and disclose my brokerage.'**
  String get roleBrokerBody;

  /// No description provided for @roleTenantBody.
  ///
  /// In en, this message translates to:
  /// **'I am looking for a home, a PG or a roommate.'**
  String get roleTenantBody;

  /// No description provided for @roleFixedNote.
  ///
  /// In en, this message translates to:
  /// **'Your role cannot be changed later. If you need a second role, sign up again with a second email address.'**
  String get roleFixedNote;

  /// No description provided for @roleContinueAs.
  ///
  /// In en, this message translates to:
  /// **'Continue as {role}'**
  String roleContinueAs(Object role);

  /// No description provided for @signUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get signUpTitle;

  /// No description provided for @signUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You are signing up as {role}.'**
  String signUpSubtitle(Object role);

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'As it should appear on your signature'**
  String get fullNameHint;

  /// No description provided for @fullNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter your first and last name.'**
  String get fullNameError;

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

  /// No description provided for @passwordHelper.
  ///
  /// In en, this message translates to:
  /// **'8 to 64 characters.'**
  String get passwordHelper;

  /// No description provided for @passwordError.
  ///
  /// In en, this message translates to:
  /// **'Use 8 to 64 characters.'**
  String get passwordError;

  /// No description provided for @usePassword.
  ///
  /// In en, this message translates to:
  /// **'Set a password as well'**
  String get usePassword;

  /// No description provided for @usePasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise you sign in with a code sent to your email.'**
  String get usePasswordHint;

  /// No description provided for @ageConfirm.
  ///
  /// In en, this message translates to:
  /// **'I confirm that I am 18 years of age or older.'**
  String get ageConfirm;

  /// No description provided for @termsAccept.
  ///
  /// In en, this message translates to:
  /// **'I accept the Terms of use and the Privacy notice.'**
  String get termsAccept;

  /// No description provided for @viewTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get viewTerms;

  /// No description provided for @viewPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get viewPrivacy;

  /// No description provided for @promoOptIn.
  ///
  /// In en, this message translates to:
  /// **'Send me offers and news. You can turn this off at any time.'**
  String get promoOptIn;

  /// No description provided for @consentRequired.
  ///
  /// In en, this message translates to:
  /// **'Please confirm both statements to continue.'**
  String get consentRequired;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue.'**
  String get signInSubtitle;

  /// No description provided for @signInWithCode.
  ///
  /// In en, this message translates to:
  /// **'Email me a code'**
  String get signInWithCode;

  /// No description provided for @signInWithPassword.
  ///
  /// In en, this message translates to:
  /// **'Use my password'**
  String get signInWithPassword;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'New to BricksMela? Create an account'**
  String get noAccount;

  /// No description provided for @googleNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No BricksMela account uses this Google account yet. Choose a role to create one.'**
  String get googleNoAccount;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetTitle;

  /// No description provided for @resetBody.
  ///
  /// In en, this message translates to:
  /// **'We will email you a code. Enter it with your new password. Resetting signs you out on other devices.'**
  String get resetBody;

  /// No description provided for @resetSend.
  ///
  /// In en, this message translates to:
  /// **'Email me a code'**
  String get resetSend;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'Your password has been changed. Please sign in.'**
  String get resetDone;

  /// No description provided for @codeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get codeTitle;

  /// No description provided for @codeSentEmail.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}. It is valid for 10 minutes.'**
  String codeSentEmail(Object email);

  /// No description provided for @codeSentWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'We sent a code on WhatsApp to +91 {number}. It is valid for 10 minutes.'**
  String codeSentWhatsApp(Object number);

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get codeLabel;

  /// No description provided for @codeResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get codeResend;

  /// No description provided for @codeResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds} s'**
  String codeResendIn(Object seconds);

  /// No description provided for @codeResent.
  ///
  /// In en, this message translates to:
  /// **'A new code has been sent.'**
  String get codeResent;

  /// No description provided for @codeVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get codeVerify;

  /// No description provided for @waTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your WhatsApp number'**
  String get waTitle;

  /// No description provided for @waBody.
  ///
  /// In en, this message translates to:
  /// **'Your number is verified once before it is ever shown or shared. Verification proves you control the number.'**
  String get waBody;

  /// No description provided for @waNumber.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp number'**
  String get waNumber;

  /// No description provided for @waNumberError.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit Indian mobile number.'**
  String get waNumberError;

  /// No description provided for @waSend.
  ///
  /// In en, this message translates to:
  /// **'Send code on WhatsApp'**
  String get waSend;

  /// No description provided for @waVerified.
  ///
  /// In en, this message translates to:
  /// **'Your WhatsApp number is verified.'**
  String get waVerified;

  /// No description provided for @codeSentSms.
  ///
  /// In en, this message translates to:
  /// **'We sent a code by SMS to +91 {number}. It is valid for 10 minutes.'**
  String codeSentSms(Object number);

  /// No description provided for @codeSentSmsIfKnown.
  ///
  /// In en, this message translates to:
  /// **'If +91 {number} is verified on a BricksMela account, we sent it a code by SMS. It is valid for 10 minutes.'**
  String codeSentSmsIfKnown(Object number);

  /// No description provided for @smsSend.
  ///
  /// In en, this message translates to:
  /// **'Send code by SMS'**
  String get smsSend;

  /// No description provided for @callTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a calling number'**
  String get callTitle;

  /// No description provided for @callBody.
  ///
  /// In en, this message translates to:
  /// **'Tenants call this number; WhatsApp messages still go to your WhatsApp number. We verify it with a code by SMS.'**
  String get callBody;

  /// No description provided for @callNumber.
  ///
  /// In en, this message translates to:
  /// **'Calling number'**
  String get callNumber;

  /// No description provided for @callVerified.
  ///
  /// In en, this message translates to:
  /// **'Your calling number is verified.'**
  String get callVerified;

  /// No description provided for @phoneSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your phone number'**
  String get phoneSignInAction;

  /// No description provided for @phoneSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your phone'**
  String get phoneSignInTitle;

  /// No description provided for @phoneSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the WhatsApp or calling number verified on your account. We will send a code by SMS.'**
  String get phoneSignInBody;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneNumber;

  /// No description provided for @legalUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Our terms have changed'**
  String get legalUpdateTitle;

  /// No description provided for @legalUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'We have made an important change to our terms and privacy notice. Please read and accept them to continue.'**
  String get legalUpdateBody;

  /// No description provided for @legalAccept.
  ///
  /// In en, this message translates to:
  /// **'I accept the updated terms'**
  String get legalAccept;

  /// No description provided for @legalRead.
  ///
  /// In en, this message translates to:
  /// **'Read the terms'**
  String get legalRead;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;
}

class _AuthL10nDelegate extends LocalizationsDelegate<AuthL10n> {
  const _AuthL10nDelegate();

  @override
  Future<AuthL10n> load(Locale locale) {
    return SynchronousFuture<AuthL10n>(lookupAuthL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AuthL10nDelegate old) => false;
}

AuthL10n lookupAuthL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AuthL10nEn();
  }

  throw FlutterError(
    'AuthL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
