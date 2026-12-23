// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'core_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class CoreL10nEn extends CoreL10n {
  CoreL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'BricksMela';

  @override
  String get poweredBy => 'Powered by ORBELYON TECHNOLOGIES';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionSave => 'Save';

  @override
  String get actionRetry => 'Try again';

  @override
  String get actionClose => 'Close';

  @override
  String get actionDone => 'Done';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionSubmit => 'Submit';

  @override
  String get actionReport => 'Report';

  @override
  String get actionSignIn => 'Sign in';

  @override
  String get actionSignUp => 'Sign up';

  @override
  String get optional => '(optional)';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get notStated => 'Not stated';

  @override
  String get showPassword => 'Show or hide password';

  @override
  String get increase => 'Increase';

  @override
  String get decrease => 'Decrease';

  @override
  String get errTitle => 'Something went wrong';

  @override
  String get errNetwork => 'We couldn\'t reach BricksMela. Check your connection and try again.';

  @override
  String get errServer => 'Something went wrong on our side. Please try again in a moment.';

  @override
  String get errRateLimited => 'Please wait a moment and try again.';

  @override
  String errRateLimitedSeconds(Object seconds) {
    return 'Please wait $seconds seconds and try again.';
  }

  @override
  String get errUnauthorized => 'The email, password or code is not correct.';

  @override
  String get errSessionExpired => 'You have been signed out. Please sign in again.';

  @override
  String get errForbidden => 'This action is not available for your account.';

  @override
  String get errNotFound => 'We couldn\'t find that. It may no longer be available.';

  @override
  String get errValidation => 'Please correct the highlighted fields.';

  @override
  String get errInvalidCode => 'That code is wrong or has expired. Check it and try again.';

  @override
  String get errPlanRequired => 'You need an active plan to do this.';

  @override
  String get errNumberNotVerified => 'Verify your WhatsApp number first.';

  @override
  String get errFairUse => 'You have reached today\'s fair-use limit. It resets at midnight IST.';

  @override
  String get errAlreadyTagged => 'You have already tagged this property.';

  @override
  String get errNameMismatch => 'The name you typed does not match the name on your account.';

  @override
  String get errSuspended => 'Your account is suspended. Open Help to see the reason or to appeal.';

  @override
  String get errIntegrity => 'This action is not available on this device. You can still browse listings.';

  @override
  String get errPromo => 'This promo code is not valid for this purchase.';

  @override
  String get errEmailInUse => 'An account already exists for this email. Sign in instead.';

  @override
  String get errWeakPassword => 'Choose a stronger password of 8 to 64 characters.';

  @override
  String get errDailyLimit => 'You have reached today\'s limit. Please try again tomorrow.';

  @override
  String get errConflict => 'This can\'t be done right now. Refresh and try again.';

  @override
  String get errSentDifferently => 'This request was already sent with different details. Please start it again.';

  @override
  String get offlineTitle => 'You are offline';

  @override
  String amountPerMonth(Object amount) {
    return '$amount / month';
  }

  @override
  String amountFromPerMonth(Object amount) {
    return 'From $amount / month';
  }

  @override
  String get rentOnRequest => 'Rent not stated';

  @override
  String ratingSummary(Object rating, Object count) {
    return '$rating ($count)';
  }

  @override
  String ratingSemantics(Object rating, Object count) {
    return 'Rated $rating out of 5 from $count reviews';
  }

  @override
  String get noReviewsYet => 'No reviews yet';

  @override
  String morePhotos(Object count) {
    return '+$count photos';
  }

  @override
  String get timeJustNow => 'Just now';

  @override
  String timeMinutesAgo(Object count) {
    return '$count min ago';
  }

  @override
  String timeHoursAgo(Object count) {
    return '$count h ago';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days ago', one: '1 day ago');
    return '$_temp0';
  }

  @override
  String get availableNow => 'Available now';

  @override
  String availableFrom(Object date) {
    return 'Available from $date';
  }

  @override
  String get hours24 => '24 hours';

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days', one: '1 day');
    return '$_temp0';
  }

  @override
  String monthsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count months', one: '1 month');
    return '$_temp0';
  }

  @override
  String roleLabel(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'owner': 'Owner',
      'broker': 'Broker',
      'tenant': 'Tenant',
      'other': 'Member',
    });
    return '$_temp0';
  }

  @override
  String categoryLabel(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'house': 'House',
      'villa': 'Villa',
      'flat': 'Flat / Apartment',
      'pg': 'PG',
      'hostel': 'Hostel',
      'roommate': 'Room / Roommate',
      'other': 'Property',
    });
    return '$_temp0';
  }

  @override
  String listingStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'draft': 'Draft',
      'pendingReview': 'Pending review',
      'changesRequested': 'Changes requested',
      'live': 'Live',
      'liveNotConfirmed': 'Live - not confirmed recently',
      'pausedNotConfirmed': 'Paused - not confirmed',
      'pausedPlanExpired': 'Paused - plan expired',
      'pausedByPublisher': 'Paused by you',
      'full': 'Full',
      'rented': 'Rented',
      'suspended': 'Suspended',
      'rejected': 'Rejected',
      'deleted': 'Deleted',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String bhkLabel(String bhk) {
    String _temp0 = intl.Intl.selectLogic(bhk, {
      'rk1': '1 RK',
      'bhk1': '1 BHK',
      'bhk2': '2 BHK',
      'bhk3': '3 BHK',
      'bhk4': '4 BHK',
      'bhk5': '5 BHK',
      'privateRoom': 'Private room',
      'sharedRoom': 'Shared room',
      'other': 'Room',
    });
    return '$_temp0';
  }

  @override
  String sharingLabel(String sharing) {
    String _temp0 = intl.Intl.selectLogic(sharing, {
      'single': 'Single',
      'twoSharing': 'Double sharing',
      'threeSharing': 'Triple sharing',
      'fourPlus': '4 or more sharing',
      'other': 'Sharing',
    });
    return '$_temp0';
  }

  @override
  String furnishingLabel(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'furnished': 'Furnished',
      'semiFurnished': 'Semi-furnished',
      'unfurnished': 'Unfurnished',
      'other': 'Not stated',
    });
    return '$_temp0';
  }

  @override
  String foodLabel(String food) {
    String _temp0 = intl.Intl.selectLogic(food, {
      'included': 'Food included in rent',
      'extraCost': 'Food at extra cost',
      'notAvailable': 'Food not available',
      'other': 'Not stated',
    });
    return '$_temp0';
  }

  @override
  String mealLabel(String meal) {
    String _temp0 = intl.Intl.selectLogic(meal, {
      'breakfast': 'Breakfast',
      'lunch': 'Lunch',
      'dinner': 'Dinner',
      'other': 'Meal',
    });
    return '$_temp0';
  }

  @override
  String dietLabel(String diet) {
    String _temp0 = intl.Intl.selectLogic(diet, {
      'veg': 'Veg',
      'nonVeg': 'Non-veg',
      'both': 'Veg and non-veg',
      'other': 'Not stated',
    });
    return '$_temp0';
  }

  @override
  String preferenceLabel(String preference) {
    String _temp0 = intl.Intl.selectLogic(preference, {
      'family': 'Family',
      'bachelorMen': 'Bachelor men',
      'bachelorWomen': 'Bachelor women',
      'students': 'Students',
      'workingProfessionals': 'Working professionals',
      'couples': 'Couples',
      'other': 'Anyone',
    });
    return '$_temp0';
  }

  @override
  String genderLabel(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'male': 'Men',
      'female': 'Women',
      'any': 'Any gender',
      'other': 'Not stated',
    });
    return '$_temp0';
  }

  @override
  String nearbyLabel(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'metro': 'Metro',
      'railway': 'Railway station',
      'busStop': 'Bus stop',
      'landmark': 'Landmark',
      'market': 'Market',
      'hospital': 'Hospital',
      'school': 'School / College',
      'office': 'Office area',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String bandLabel(String band) {
    String _temp0 = intl.Intl.selectLogic(band, {
      'under500m': 'Under 500 m',
      'km05to1': '0.5 - 1 km',
      'km1to2': '1 - 2 km',
      'km2to5': '2 - 5 km',
      'km5plus': '5 km+',
      'other': 'Nearby',
    });
    return '$_temp0';
  }

  @override
  String photoLabel(String label) {
    String _temp0 = intl.Intl.selectLogic(label, {
      'mainRoom': 'Main room',
      'livingRoom': 'Living room',
      'diningRoom': 'Dining room',
      'bedroom1': 'Bedroom 1',
      'bedroom2': 'Bedroom 2',
      'bedroom3': 'Bedroom 3',
      'bedroom4': 'Bedroom 4',
      'bedroom5': 'Bedroom 5',
      'kitchen': 'Kitchen',
      'washroom': 'Washroom',
      'balcony': 'Balcony',
      'exterior': 'Exterior',
      'entrance': 'Entrance',
      'parking': 'Parking',
      'commonArea': 'Common area',
      'amenities': 'Amenities',
      'other': 'Photo',
    });
    return '$_temp0';
  }

  @override
  String leadStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'fresh': 'New',
      'contacted': 'Contacted',
      'visitScheduled': 'Visit scheduled',
      'negotiation': 'Negotiation',
      'converted': 'Converted',
      'closed': 'Closed',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String sortLabel(String sort) {
    String _temp0 = intl.Intl.selectLogic(sort, {
      'bestMatch': 'Best Match',
      'nearest': 'Nearest first',
      'farthest': 'Farthest first',
      'rentLowToHigh': 'Rent: Low to High',
      'rentHighToLow': 'Rent: High to Low',
      'newest': 'Newest first',
      'oldest': 'Oldest first',
      'recentlyUpdated': 'Recently updated',
      'depositLow': 'Lowest security deposit',
      'depositHigh': 'Highest security deposit',
      'rentPerSqftLow': 'Lowest rent per sq. ft.',
      'rentPerSqftHigh': 'Highest rent per sq. ft.',
      'areaLargest': 'Largest area first',
      'areaSmallest': 'Smallest area first',
      'availableSoonest': 'Available soonest',
      'highestRated': 'Highest rated',
      'mostReviewed': 'Most reviewed',
      'mostComplete': 'Most photos / most complete',
      'other': 'Sort',
    });
    return '$_temp0';
  }

  @override
  String flagLabel(String flag) {
    String _temp0 = intl.Intl.selectLogic(flag, {
      'foodIncluded': 'Food included',
      'foodAvailable': 'Food available',
      'rating4Plus': 'Rated 4+ stars',
      'recentlyConfirmed': 'Recently confirmed',
      'electricityIncluded': 'Electricity included',
      'maintenanceIncluded': 'Maintenance included',
      'noBrokerage': 'No brokerage',
      'couplesAllowed': 'Unmarried couples allowed',
      'visitorsAllowed': 'Visitors allowed',
      'petsAllowed': 'Pets allowed',
      'nonVegAllowed': 'Non-veg allowed',
      'smokingAllowed': 'Smoking allowed',
      'access24h': '24-hour access',
      'ownerNotOnPremises': 'Owner not on premises',
      'attachedWashroom': 'Attached washroom',
      'bikeParking': 'Bike parking',
      'carParking': 'Car parking',
      'lift': 'Lift',
      'powerBackup': 'Power backup',
      'gasPipeline': 'Gas pipeline',
      'wifi': 'Wi-Fi',
      'gated': 'Gated / security',
      'ac': 'AC',
      'nearMetro': 'Metro nearby',
      'nearRailway': 'Railway station nearby',
      'nearBusStop': 'Bus stop nearby',
      'other': 'Filter',
    });
    return '$_temp0';
  }

  @override
  String reportReasonLabel(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'fake': 'Fake listing',
      'rented': 'Already rented / not available',
      'wrongDetails': 'Wrong details',
      'wrongLocation': 'Wrong location',
      'duplicate': 'Duplicate',
      'offensive': 'Offensive content',
      'brokerNotDisclosed': 'Broker not disclosed',
      'discriminatoryRule': 'Discriminatory rule',
      'other': 'Something else',
    });
    return '$_temp0';
  }

  @override
  String ticketStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'open': 'Open',
      'inProgress': 'In progress',
      'waitingForUser': 'Waiting for you',
      'resolved': 'Resolved',
      'closed': 'Closed',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String moveInItemLabel(String item) {
    String _temp0 = intl.Intl.selectLogic(item, {
      'deposit': 'Security deposit',
      'advanceRent': 'Advance rent',
      'firstMonthRent': 'First month\'s rent',
      'brokerage': 'Brokerage',
      'oneTimeCharges': 'One-time charges',
      'other': 'Charge',
    });
    return '$_temp0';
  }

  @override
  String notificationTypeLabel(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'leads': 'New leads',
      'listingStatus': 'Listing updates',
      'plan': 'Plan reminders',
      'availability': 'Availability reminders',
      'reviews': 'New reviews',
      'savedSearch': 'Saved-search alerts',
      'support': 'Support replies',
      'refunds': 'Refund status',
      'other': 'Notifications',
    });
    return '$_temp0';
  }

  @override
  String placeKindLabel(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'pincode': 'PIN code',
      'locality': 'Locality',
      'city': 'City',
      'landmark': 'Landmark',
      'area': 'Area',
      'district': 'District',
      'state': 'State',
      'other': 'Place',
    });
    return '$_temp0';
  }

  @override
  String get licencesTitle => 'Open-source licences';

  @override
  String get licencesIntro =>
      'BricksMela is built with the free software and fonts listed here. Choose one to read its licence.';

  @override
  String get licencesDataCredit =>
      'PIN code data: Department of Posts, Government of India, from the Open Government Data Platform India (data.gov.in), under the Government Open Data Licence - India.';

  @override
  String licenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count licences', one: '1 licence');
    return '$_temp0';
  }
}
