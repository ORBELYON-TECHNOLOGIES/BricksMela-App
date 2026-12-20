// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'listing_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class ListingL10nEn extends ListingL10n {
  ListingL10nEn([String locale = 'en']) : super(locale);

  @override
  String get saveFavourite => 'Save to favourites';

  @override
  String get removeFavourite => 'Remove from favourites';

  @override
  String get signUpToSave => 'Sign up as a tenant to save homes you like.';

  @override
  String get featured => 'Featured';

  @override
  String get unlockCaption => 'Unlock with a tenant plan';

  @override
  String get unlockTitle => 'Unlock everything with a tenant plan';

  @override
  String get unlockBody => 'One plan opens every listing on BricksMela while it is active.';

  @override
  String get unlockPhotos => 'All photos of every home';

  @override
  String get unlockDetails => 'Full details, rooms, rules and charges';

  @override
  String get unlockAddress => 'Locality, PIN code and the full address';

  @override
  String get unlockContact => 'The owner or broker\'s phone and WhatsApp';

  @override
  String get unlockReviews => 'Reviews, replies and honest signals';

  @override
  String get unlockButtonPlain => 'Unlock everything';

  @override
  String get previewOnlyPublisher =>
      'Owners and brokers see the free preview only. Search and tenant plans are for tenant accounts.';

  @override
  String photoCounter(Object index, Object total) {
    return '$index of $total';
  }

  @override
  String get moveInTitle => 'Total move-in cost';

  @override
  String get moveInPartial => 'Total of the stated amounts';

  @override
  String get moveInNotStated => 'Not stated by the publisher';

  @override
  String get roomOptions => 'Room options';

  @override
  String bedsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count beds available',
      one: '1 bed available',
      zero: 'Full',
    );
    return '$_temp0';
  }

  @override
  String perPerson(Object amount) {
    return '$amount / person / month';
  }

  @override
  String get deposit => 'Security deposit';

  @override
  String get keyFacts => 'Key facts';

  @override
  String get factType => 'Type';

  @override
  String get factArea => 'Built-up area';

  @override
  String areaSqft(Object area) {
    return '$area sq. ft.';
  }

  @override
  String get factFloor => 'Floor';

  @override
  String floorOf(Object floor, Object total) {
    return '$floor of $total';
  }

  @override
  String get factWashrooms => 'Washrooms';

  @override
  String get factAge => 'Property age';

  @override
  String ageYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count years', one: '1 year', zero: 'New');
    return '$_temp0';
  }

  @override
  String get factFacing => 'Facing';

  @override
  String get factFurnishing => 'Furnishing';

  @override
  String get amenities => 'Amenities';

  @override
  String get furnishingItems => 'What is provided';

  @override
  String get food => 'Food';

  @override
  String foodExtra(Object amount) {
    return 'Extra $amount / month';
  }

  @override
  String get charges => 'Rent and charges';

  @override
  String get rent => 'Monthly rent';

  @override
  String get advanceRent => 'Advance rent';

  @override
  String get maintenance => 'Maintenance';

  @override
  String get included => 'Included in rent';

  @override
  String extraAmount(Object amount) {
    return 'Extra $amount';
  }

  @override
  String get paidSeparately => 'Paid separately';

  @override
  String get electricity => 'Electricity';

  @override
  String get water => 'Water';

  @override
  String get brokerage => 'Brokerage';

  @override
  String get negotiable => 'Rent negotiable';

  @override
  String get depositTerms => 'Deposit refund';

  @override
  String get rules => 'House rules';

  @override
  String get whoCanStay => 'Who can stay';

  @override
  String get gender => 'For';

  @override
  String get ruleCouples => 'Unmarried couples';

  @override
  String get ruleVisitors => 'Visitors';

  @override
  String get ruleOvernight => 'Overnight guests';

  @override
  String get ruleSmoking => 'Smoking';

  @override
  String get ruleAlcohol => 'Alcohol';

  @override
  String get rulePets => 'Pets';

  @override
  String get ruleNonVeg => 'Non-veg cooking';

  @override
  String get ruleOwner => 'Owner lives on premises';

  @override
  String get allowed => 'Allowed';

  @override
  String get notAllowed => 'Not allowed';

  @override
  String get gate => 'Gate timings';

  @override
  String gateHours(Object open, Object close) {
    return '$open to $close';
  }

  @override
  String get terms => 'Rental terms';

  @override
  String get availability => 'Availability';

  @override
  String get agreement => 'Agreement';

  @override
  String get lockIn => 'Lock-in period';

  @override
  String get notice => 'Notice period';

  @override
  String get location => 'Location';

  @override
  String get locationExact => 'Exact location';

  @override
  String get locationApprox => 'Approximate location';

  @override
  String aboutKm(Object km) {
    return 'About $km km away';
  }

  @override
  String exactKm(Object km) {
    return '$km km away';
  }

  @override
  String get addressOnCall => 'Exact address shared on call';

  @override
  String get landmark => 'Landmark';

  @override
  String get nearby => 'Nearby places';

  @override
  String get asStated => 'As stated by the publisher';

  @override
  String get about => 'About this home';

  @override
  String get signalNewToday => 'New today';

  @override
  String signalUpdated(Object when) {
    return 'Updated $when';
  }

  @override
  String signalViewed(Object count) {
    return '$count people viewed today';
  }

  @override
  String signalSaved(Object count) {
    return 'Saved by $count people';
  }

  @override
  String get signalBelowTypical => 'Below typical rent for this area';

  @override
  String get signalConfirmed => 'Recently confirmed';

  @override
  String get signalNotConfirmed => 'Not confirmed recently';

  @override
  String publisherSince(Object date) {
    return 'On BricksMela since $date';
  }

  @override
  String get whatsappVerified => 'WhatsApp verified';

  @override
  String get showNumber => 'Show number';

  @override
  String bestTime(Object window) {
    return 'Best time to call: $window';
  }

  @override
  String get call => 'Call';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String whatsappMessage(Object name) {
    return 'Hi, I found \"$name\" on BricksMela and I am interested. Is it still available?';
  }

  @override
  String contactTitle(Object name) {
    return 'Contact $name';
  }

  @override
  String tapsLeft(Object count) {
    return '$count number views left today';
  }

  @override
  String get cannotOpen => 'We couldn\'t open that app on this device.';

  @override
  String get tag => 'I am interested';

  @override
  String get tagged => 'Interest sent';

  @override
  String get tagTitle => 'Share your interest';

  @override
  String get tagIntro =>
      'Tag is optional. The owner sees only what you choose to share below, and only after you confirm.';

  @override
  String tagShareName(Object name) {
    return 'Your name: $name';
  }

  @override
  String tagShareVia(Object number) {
    return 'How may they contact you on +91 $number?';
  }

  @override
  String get tagShareNumberPending => 'How may they contact you? You will verify your WhatsApp number next.';

  @override
  String get tagMessage => 'Message';

  @override
  String get tagMessageHint => 'For example, when you would like to visit';

  @override
  String get tagRoomOption => 'Room option you are interested in';

  @override
  String get tagConsent => 'I agree to share these details with the publisher of this listing.';

  @override
  String get tagNeedMethod => 'Choose at least one way to be contacted.';

  @override
  String get tagConfirm => 'Send my interest';

  @override
  String get tagSent => 'Interest sent. The publisher can now contact you.';

  @override
  String get tagWithdraw => 'Withdraw interest';

  @override
  String get tagWithdrawTitle => 'Withdraw your interest?';

  @override
  String get tagWithdrawBody => 'The publisher will no longer see your number. You can Tag again later.';

  @override
  String get tagWithdrawn => 'Your interest has been withdrawn.';

  @override
  String get reviews => 'Reviews';

  @override
  String get reviewWrite => 'Rate this home';

  @override
  String get reviewEdit => 'Edit your review';

  @override
  String reviewStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count stars', one: '1 star');
    return '$_temp0';
  }

  @override
  String get reviewComment => 'Your comment';

  @override
  String get reviewHint => 'What should the next tenant know?';

  @override
  String get reviewSaved => 'Thank you. Your review has been submitted.';

  @override
  String get reviewDelete => 'Delete my review';

  @override
  String get reviewDeleted => 'Your review has been deleted.';

  @override
  String get reviewNeedsTag => 'You can review a home after you Tag it, while your plan is active.';

  @override
  String get ownerReply => 'Reply from the publisher';

  @override
  String get alsoListedBy => 'Also listed by';

  @override
  String get reportTitle => 'Report this listing';

  @override
  String get reportReviewTitle => 'Report this review';

  @override
  String get reportReason => 'What is wrong?';

  @override
  String get reportNote => 'Anything else we should know?';

  @override
  String get reportSend => 'Send report';

  @override
  String get reportSent => 'Thank you. We will review it and tell you the outcome.';

  @override
  String get favouritesTitle => 'Favourites';

  @override
  String get favouritesEmptyTitle => 'No favourites yet';

  @override
  String get favouritesEmptyBody => 'Tap the heart on any home to keep it here.';

  @override
  String get favouritesSignedOut => 'Sign up as a tenant to save homes and compare them.';

  @override
  String get startSearching => 'Search homes';

  @override
  String get compare => 'Compare';

  @override
  String compareSelected(Object count) {
    return 'Compare ($count)';
  }

  @override
  String get comparePick => 'Select 2 or 3 homes to compare';

  @override
  String get compareLocked => 'Unlock to compare';

  @override
  String get compareTitle => 'Compare homes';

  @override
  String get selectForCompare => 'Select to compare';

  @override
  String get taggedTitle => 'Tagged';

  @override
  String get taggedEmptyTitle => 'Nothing tagged yet';

  @override
  String get taggedEmptyBody => 'When you tell an owner you are interested, the home appears here.';

  @override
  String taggedOn(Object date) {
    return 'Tagged on $date';
  }

  @override
  String taggedShared(Object methods) {
    return 'You shared: $methods';
  }

  @override
  String get withdrawnOn => 'Withdrawn';

  @override
  String get contactHidden => 'Subscribe again to see the contact details.';

  @override
  String get rate => 'Rate';

  @override
  String yourRating(Object stars) {
    return 'Your rating: $stars';
  }

  @override
  String get listingGone => 'This listing is no longer available.';

  @override
  String get listingGoneBody => 'It may have been rented out or removed by the publisher.';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get share => 'Share listing';

  @override
  String whatsappOn(Object number) {
    return 'WhatsApp: +91 $number';
  }

  @override
  String get idVerified => 'Verified ID';
}
