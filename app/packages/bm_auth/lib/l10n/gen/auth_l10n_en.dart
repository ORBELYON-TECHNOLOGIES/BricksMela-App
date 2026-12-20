// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'auth_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AuthL10nEn extends AuthL10n {
  AuthL10nEn([String locale = 'en']) : super(locale);

  @override
  String get intro1Title => 'Homes to rent, all across India';

  @override
  String get intro1Body => 'Houses, villas, flats, PGs, hostels and rooms. Rent only: never for sale.';

  @override
  String get intro2Title => 'Search free. Unlock everything with one plan.';

  @override
  String get intro2Body =>
      'See a free preview of every home. A tenant plan opens all photos, details, the address and the owner\'s number.';

  @override
  String get intro3Title => 'Honest, verified, respectful';

  @override
  String get intro3Body =>
      'Signed declarations, WhatsApp-verified numbers and real reviews. No commission and no fake urgency.';

  @override
  String get introSkip => 'Skip';

  @override
  String get introNext => 'Next';

  @override
  String get getStarted => 'Create an account';

  @override
  String get haveAccount => 'I already have an account';

  @override
  String get browseAsGuest => 'Browse as a guest';

  @override
  String get roleTitle => 'How will you use BricksMela?';

  @override
  String get roleSubtitle => 'Choose one. The app adapts to your role.';

  @override
  String get roleOwnerBody => 'I own a property and want to rent it out.';

  @override
  String get roleBrokerBody => 'I list properties for owners and disclose my brokerage.';

  @override
  String get roleTenantBody => 'I am looking for a home, a PG or a roommate.';

  @override
  String get roleFixedNote =>
      'Your role cannot be changed later. If you need a second role, sign up again with a second email address.';

  @override
  String roleContinueAs(Object role) {
    return 'Continue as $role';
  }

  @override
  String get signUpTitle => 'Create your account';

  @override
  String signUpSubtitle(Object role) {
    return 'You are signing up as $role.';
  }

  @override
  String get fullName => 'Full name';

  @override
  String get fullNameHint => 'As it should appear on your signature';

  @override
  String get fullNameError => 'Enter your first and last name.';

  @override
  String get email => 'Email address';

  @override
  String get emailError => 'Enter a valid email address.';

  @override
  String get password => 'Password';

  @override
  String get passwordHelper => '8 to 64 characters.';

  @override
  String get passwordError => 'Use 8 to 64 characters.';

  @override
  String get usePassword => 'Set a password as well';

  @override
  String get usePasswordHint => 'Otherwise you sign in with a code sent to your email.';

  @override
  String get ageConfirm => 'I confirm that I am 18 years of age or older.';

  @override
  String get termsAccept => 'I accept the Terms of use and the Privacy notice.';

  @override
  String get viewTerms => 'Terms of use';

  @override
  String get viewPrivacy => 'Privacy notice';

  @override
  String get promoOptIn => 'Send me offers and news. You can turn this off at any time.';

  @override
  String get consentRequired => 'Please confirm both statements to continue.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orDivider => 'or';

  @override
  String get signInTitle => 'Welcome back';

  @override
  String get signInSubtitle => 'Sign in to continue.';

  @override
  String get signInWithCode => 'Email me a code';

  @override
  String get signInWithPassword => 'Use my password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get noAccount => 'New to BricksMela? Create an account';

  @override
  String get googleNoAccount => 'No BricksMela account uses this Google account yet. Choose a role to create one.';

  @override
  String get resetTitle => 'Reset your password';

  @override
  String get resetBody =>
      'We will email you a code. Enter it with your new password. Resetting signs you out on other devices.';

  @override
  String get resetSend => 'Email me a code';

  @override
  String get newPassword => 'New password';

  @override
  String get resetDone => 'Your password has been changed. Please sign in.';

  @override
  String get codeTitle => 'Enter the 6-digit code';

  @override
  String codeSentEmail(Object email) {
    return 'We sent a code to $email. It is valid for 10 minutes.';
  }

  @override
  String codeSentWhatsApp(Object number) {
    return 'We sent a code on WhatsApp to +91 $number. It is valid for 10 minutes.';
  }

  @override
  String get codeLabel => 'Verification code';

  @override
  String get codeResend => 'Resend code';

  @override
  String codeResendIn(Object seconds) {
    return 'Resend in $seconds s';
  }

  @override
  String get codeResent => 'A new code has been sent.';

  @override
  String get codeVerify => 'Verify';

  @override
  String get waTitle => 'Verify your WhatsApp number';

  @override
  String get waBody =>
      'Your number is verified once before it is ever shown or shared. Verification proves you control the number.';

  @override
  String get waNumber => 'WhatsApp number';

  @override
  String get waNumberError => 'Enter a 10-digit Indian mobile number.';

  @override
  String get waSend => 'Send code on WhatsApp';

  @override
  String get waVerified => 'Your WhatsApp number is verified.';

  @override
  String codeSentSms(Object number) {
    return 'We sent a code by SMS to +91 $number. It is valid for 10 minutes.';
  }

  @override
  String codeSentSmsIfKnown(Object number) {
    return 'If +91 $number is verified on a BricksMela account, we sent it a code by SMS. It is valid for 10 minutes.';
  }

  @override
  String get smsSend => 'Send code by SMS';

  @override
  String get callTitle => 'Add a calling number';

  @override
  String get callBody =>
      'Tenants call this number; WhatsApp messages still go to your WhatsApp number. We verify it with a code by SMS.';

  @override
  String get callNumber => 'Calling number';

  @override
  String get callVerified => 'Your calling number is verified.';

  @override
  String get phoneSignInAction => 'Sign in with your phone number';

  @override
  String get phoneSignInTitle => 'Sign in with your phone';

  @override
  String get phoneSignInBody =>
      'Enter the WhatsApp or calling number verified on your account. We will send a code by SMS.';

  @override
  String get phoneNumber => 'Mobile number';

  @override
  String get legalUpdateTitle => 'Our terms have changed';

  @override
  String get legalUpdateBody =>
      'We have made an important change to our terms and privacy notice. Please read and accept them to continue.';

  @override
  String get legalAccept => 'I accept the updated terms';

  @override
  String get legalRead => 'Read the terms';

  @override
  String get signOut => 'Sign out';
}
