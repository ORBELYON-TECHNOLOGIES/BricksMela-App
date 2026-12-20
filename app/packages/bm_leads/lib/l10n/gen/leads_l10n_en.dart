// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'leads_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LeadsL10nEn extends LeadsL10n {
  LeadsL10nEn([String locale = 'en']) : super(locale);

  @override
  String hello(Object name) {
    return 'Hello, $name';
  }

  @override
  String get liveListings => 'Live listings';

  @override
  String get newLeads => 'New leads';

  @override
  String get viewsWeek => 'Views this week';

  @override
  String get avgRating => 'Average rating';

  @override
  String get noRating => '—';

  @override
  String get planCard => 'Your plan';

  @override
  String planActive(Object date) {
    return 'Active until $date';
  }

  @override
  String get planWaiting => 'Waiting for your first live listing';

  @override
  String get planNone => 'No active plan';

  @override
  String get planEnded => 'Your plan has ended';

  @override
  String get managePlan => 'Manage plan';

  @override
  String get choosePlan => 'Choose a plan';

  @override
  String availabilityBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count listings need an availability confirmation.',
      one: '1 listing needs an availability confirmation.',
    );
    return '$_temp0';
  }

  @override
  String get review => 'Review';

  @override
  String get analytics => 'Analytics';

  @override
  String get analyticsCaption => 'Views, saves, number taps and Tags';

  @override
  String get reviews => 'Reviews';

  @override
  String get reviewsCaption => 'Read ratings and reply';

  @override
  String get postFirst => 'Post your first property';

  @override
  String get postFirstBody => 'Your dashboard fills with leads and analytics once a listing is live.';

  @override
  String get postProperty => 'Post property';

  @override
  String get range7 => '7 days';

  @override
  String get range30 => '30 days';

  @override
  String get range90 => '90 days';

  @override
  String get rangeCustom => 'Custom';

  @override
  String rangeCustomDays(Object count) {
    return '$count days';
  }

  @override
  String get allListings => 'All listings';

  @override
  String get viewsChart => 'Views per day';

  @override
  String viewsChartSemantics(Object count, Object total) {
    return 'Views per day over the last $count days, $total in total';
  }

  @override
  String get views => 'Views';

  @override
  String get uniqueViewers => 'Unique viewers';

  @override
  String get favourites => 'Favourites';

  @override
  String get numberTaps => 'Number taps';

  @override
  String get tags => 'Tags';

  @override
  String get conversion => 'Conversion (Tags / unique viewers)';

  @override
  String get countsOnly => 'Counts only. A tenant\'s name and number reach you only through a Tag they confirm.';

  @override
  String get reviewsEmptyTitle => 'No reviews yet';

  @override
  String get reviewsEmptyBody => 'Tenants who Tagged your listing can rate it. Their reviews appear here.';

  @override
  String get reply => 'Reply';

  @override
  String get editReply => 'Edit reply';

  @override
  String get replyTitle => 'Your public reply';

  @override
  String get replyHint => 'Be courteous. One public reply per review. Contact details are removed.';

  @override
  String get replySaved => 'Your reply has been posted.';

  @override
  String get yourReply => 'Your reply';

  @override
  String get reportReview => 'Report this review';

  @override
  String get reportSent => 'Thank you. A moderator will review it.';

  @override
  String starsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count stars', one: '1 star');
    return '$_temp0';
  }

  @override
  String get leadsTitle => 'Leads';

  @override
  String get leadsSearch => 'Search by name or listing';

  @override
  String get leadsAll => 'All';

  @override
  String get leadsEmptyTitle => 'No leads yet';

  @override
  String get leadsEmptyBody => 'When a tenant Tags your property, their details appear here at once.';

  @override
  String get leadsNoMatch => 'No leads match your search.';

  @override
  String leadFor(Object listing) {
    return 'For $listing';
  }

  @override
  String get leadOption => 'Room option';

  @override
  String get withdrawn => 'Interest withdrawn';

  @override
  String get withdrawnBody => 'The tenant withdrew their interest, so their number is no longer available.';

  @override
  String get call => 'Call';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String whatsappMessage(Object name, Object listing) {
    return 'Hi $name, thank you for your interest in “$listing” on BricksMela.';
  }

  @override
  String get cannotOpen => 'We couldn\'t open that app on this device.';

  @override
  String get leadTitle => 'Lead';

  @override
  String get leadId => 'Lead ID';

  @override
  String get received => 'Received';

  @override
  String get sharedContact => 'Shared contact';

  @override
  String get message => 'Message';

  @override
  String get status => 'Status';

  @override
  String get statusHint => 'Set any status at any time. A closed lead can be reopened.';

  @override
  String get visitAt => 'Visit date and time';

  @override
  String get visitSet => 'Set visit time';

  @override
  String get visitClear => 'Clear';

  @override
  String get notes => 'Private notes';

  @override
  String get notesHint => 'Only you can see these notes.';

  @override
  String get notesSave => 'Save notes';

  @override
  String get notesSaved => 'Notes saved.';

  @override
  String get history => 'Status history';

  @override
  String get convertedHint => 'Converted? Mark the listing as rented, or reduce the available beds, from Listings.';

  @override
  String get openListings => 'Open Listings';

  @override
  String get noExport => 'Leads cannot be exported, to protect tenants\' privacy.';
}
