// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'account_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AccountL10nEn extends AccountL10n {
  AccountL10nEn([String locale = 'en']) : super(locale);

  @override
  String get guestTitle => 'Welcome to BricksMela';

  @override
  String get guestBody => 'Sign in to save homes, unlock listings and post your own.';

  @override
  String get sectionPlan => 'Plan and payments';

  @override
  String get subscription => 'Subscription';

  @override
  String subscriptionActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days left', one: '1 day left');
    return '$_temp0';
  }

  @override
  String get subscriptionNone => 'No active plan';

  @override
  String get subscriptionWaiting => 'Waiting for your first live listing';

  @override
  String get invoices => 'Invoices';

  @override
  String get roommateListings => 'My roommate listings';

  @override
  String get savedSearches => 'Saved searches';

  @override
  String get sectionSettings => 'Settings';

  @override
  String get profile => 'Profile';

  @override
  String get notifications => 'Notifications';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get haptics => 'Haptic feedback';

  @override
  String get hapticsHint => 'Subtle vibration on save, filter and success.';

  @override
  String get sectionHelp => 'Help and legal';

  @override
  String get help => 'Help and support';

  @override
  String get terms => 'Terms of use';

  @override
  String get privacyNotice => 'Privacy notice';

  @override
  String get refundPolicy => 'Refund policy';

  @override
  String get privacy => 'Privacy and your data';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutAll => 'Sign out of all devices';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String get signOutBody => 'You will need to sign in again on this device.';

  @override
  String get signOutAllBody => 'You will be signed out on every device, including this one.';

  @override
  String version(Object version) {
    return 'BricksMela $version';
  }

  @override
  String get profileTitle => 'Profile';

  @override
  String get name => 'Full name';

  @override
  String get nameNote => 'Used for the signature on your declarations. Earlier declarations keep the earlier name.';

  @override
  String get changeName => 'Change name';

  @override
  String get nameChanged => 'Your name has been changed.';

  @override
  String get nameError => 'Enter your first and last name.';

  @override
  String get email => 'Email address';

  @override
  String get changeEmail => 'Change email';

  @override
  String get newEmail => 'New email address';

  @override
  String get emailError => 'Enter a valid email address.';

  @override
  String get emailChangeBody =>
      'We will send one code to your current email and one to the new email. Other devices are signed out.';

  @override
  String codeOld(Object email) {
    return 'Code sent to $email';
  }

  @override
  String codeNew(Object email) {
    return 'Code sent to $email';
  }

  @override
  String get emailChanged => 'Your email has been changed.';

  @override
  String codeSent(Object email) {
    return 'We sent a code to $email. It is valid for 10 minutes.';
  }

  @override
  String get role => 'Role';

  @override
  String get roleFixed => 'Your role is fixed and cannot be changed.';

  @override
  String memberSince(Object date) {
    return 'On BricksMela since $date';
  }

  @override
  String get whatsapp => 'WhatsApp number';

  @override
  String get whatsappNone => 'Not verified yet';

  @override
  String get whatsappVerified => 'Verified';

  @override
  String get whatsappVerify => 'Verify number';

  @override
  String get whatsappChange => 'Change number';

  @override
  String get callingNumber => 'Calling number';

  @override
  String get callingNumberNone => 'Calls go to your WhatsApp number';

  @override
  String get callingNumberAdd => 'Add';

  @override
  String get callingNumberRemove => 'Remove';

  @override
  String get callingNumberRemoveTitle => 'Remove your calling number?';

  @override
  String get callingNumberRemoveBody => 'Calls will go to your WhatsApp number again.';

  @override
  String get suspendedTitle => 'Your account is suspended';

  @override
  String suspendedUntil(Object date, Object reason) {
    return 'Until $date. Reason: $reason';
  }

  @override
  String suspendedOpen(Object reason) {
    return 'Until it is resolved. Reason: $reason';
  }

  @override
  String get appeal => 'Appeal through a support ticket';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get pushSection => 'Push notifications';

  @override
  String get pushNote => 'Security, sign-in codes and payment messages are always sent.';

  @override
  String get quietHours => 'Alerts and offers are held between 10 pm and 8 am IST and sent at 8 am.';

  @override
  String get promoSection => 'Offers and news';

  @override
  String get promoTitle => 'Promotional notifications';

  @override
  String get promoBody => 'Offers, promo codes and new features. Off unless you choose it; turn it off any time.';

  @override
  String get saved => 'Saved';

  @override
  String get helpTitle => 'Help and support';

  @override
  String get faqSearch => 'Search help articles';

  @override
  String get faqEmpty => 'No article matches your search.';

  @override
  String get contactSupport => 'Contact support';

  @override
  String get myTickets => 'My tickets';

  @override
  String get newTicket => 'Open a ticket';

  @override
  String get ticketCategory => 'What is it about?';

  @override
  String get ticketMessage => 'How can we help?';

  @override
  String get ticketMessageHint => 'Describe the problem. Do not share passwords or card details.';

  @override
  String get ticketSend => 'Send';

  @override
  String ticketSent(Object id) {
    return 'Ticket $id opened. We aim to reply within 24 hours.';
  }

  @override
  String get ticketsEmptyTitle => 'No tickets yet';

  @override
  String get ticketsEmptyBody => 'Open a ticket and our team will reply here and by notification.';

  @override
  String ticketTitle(Object id) {
    return 'Ticket $id';
  }

  @override
  String ticketOpened(Object date) {
    return 'Opened $date';
  }

  @override
  String get ticketReply => 'Write a reply';

  @override
  String get ticketClosed => 'This ticket is closed. Open a new ticket if you still need help.';

  @override
  String get ticketReopenNote => 'Replying reopens this ticket.';

  @override
  String get fromSupport => 'BricksMela support';

  @override
  String get fromYou => 'You';

  @override
  String emailSupport(Object email) {
    return 'Email $email';
  }

  @override
  String get grievance => 'Grievance officer';

  @override
  String get firstReply => 'First reply target: 24 hours, every day.';

  @override
  String get privacyTitle => 'Privacy and your data';

  @override
  String get downloadData => 'Download my data';

  @override
  String get downloadBody =>
      'We prepare a ZIP of JSON files and a readable PDF summary of your profile, listings, leads, favourites, orders and reviews, and email you a link valid for 7 days.';

  @override
  String get downloadRequest => 'Request my data';

  @override
  String get downloadRequested => 'We are preparing your data. A link will be emailed to you.';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteBody => 'Deleting your account is permanent.';

  @override
  String get deletePoint1 => 'Auto-renew is cancelled. No refund is given for an active plan.';

  @override
  String get deletePoint2 => 'Your listings and photos are deleted.';

  @override
  String get deletePoint3 => 'Your personal data is deleted or anonymised within 30 days.';

  @override
  String get deletePoint4 =>
      'Payment, invoice, declaration and audit records are kept only as long as the law requires.';

  @override
  String get deleteConfirmTitle => 'Delete your account?';

  @override
  String get deleteConfirmBody => 'This cannot be undone. We will email you a code to confirm.';

  @override
  String get deleteContinue => 'Email me a code';

  @override
  String get deleted => 'Your account has been deleted.';

  @override
  String legalVersion(Object version, Object date) {
    return 'Version $version, published $date';
  }

  @override
  String get idVerification => 'ID verification';

  @override
  String get idVerifiedStatus => 'Verified ID';

  @override
  String get idNotVerified => 'Not verified';

  @override
  String get idVerify => 'Verify';

  @override
  String get kycTitle => 'Verify your ID with DigiLocker';

  @override
  String get kycBody =>
      'Verify your Aadhaar through DigiLocker to earn the Verified ID badge. We keep only the result and the last 4 digits, and our access to your DigiLocker ends straight away.';

  @override
  String get kycOpen => 'Open DigiLocker';

  @override
  String get kycOpenAgain => 'Open DigiLocker again';

  @override
  String get kycDone => 'I have finished in DigiLocker';

  @override
  String get kycPending => 'DigiLocker has not confirmed yet. Finish there, then tap again.';

  @override
  String get kycVerified => 'Your ID is verified.';

  @override
  String get kycNameMismatch =>
      'The name on your Aadhaar does not match your account name. Change your name in your profile, then verify again.';

  @override
  String get kycFailed => 'The verification did not complete. Please try again.';

  @override
  String get kycCannotOpen => 'DigiLocker could not be opened on this device.';
}
