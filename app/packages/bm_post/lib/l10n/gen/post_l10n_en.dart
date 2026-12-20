// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'post_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class PostL10nEn extends PostL10n {
  PostL10nEn([String locale = 'en']) : super(locale);

  @override
  String get postTitle => 'Post a property';

  @override
  String get editTitle => 'Edit property';

  @override
  String progress(Object done, Object total) {
    return '$done of $total sections complete';
  }

  @override
  String strength(Object percent) {
    return 'Listing strength $percent%';
  }

  @override
  String get strengthHint => 'Photos and optional details raise your listing strength and your place in Best Match.';

  @override
  String get saved => 'Draft saved';

  @override
  String get saving => 'Saving…';

  @override
  String get savedOffline => 'Saved on this phone. It will sync when you are online.';

  @override
  String get reviewAndSign => 'Review and sign';

  @override
  String fixSection(Object number, Object title) {
    return 'Complete section $number: $title';
  }

  @override
  String get editNeedsReview =>
      'You changed the type, address or search keywords. The listing will go back to Pending review and needs a new signature.';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get changesSaved => 'Your changes are saved.';

  @override
  String get s1 => 'Identity and address';

  @override
  String get s2 => 'Search keywords';

  @override
  String get s3 => 'Nearby places';

  @override
  String get s4 => 'Photos';

  @override
  String get s5 => 'Rooms and specifications';

  @override
  String get s6 => 'Furnishing';

  @override
  String get s7 => 'Food';

  @override
  String get s8 => 'Rent and charges';

  @override
  String get s9 => 'Move-in cost';

  @override
  String get s10 => 'House rules and who can stay';

  @override
  String get s11 => 'Gate timings';

  @override
  String get s12 => 'Rental terms';

  @override
  String get s13 => 'Description';

  @override
  String get s14 => 'Review and sign';

  @override
  String get propertyType => 'Property type';

  @override
  String get tenantRoommateOnly => 'Tenants can post Room / Roommate listings for a room they rent.';

  @override
  String get propertyName => 'Property or building name';

  @override
  String get pincode => 'PIN code';

  @override
  String get pincodeUnknown => 'We don\'t have this PIN code yet. Check it and try again.';

  @override
  String get locality => 'Locality';

  @override
  String cityStateAuto(Object city, Object district, Object state) {
    return '$city, $district, $state';
  }

  @override
  String get fullAddress => 'Full address';

  @override
  String get street => 'Street';

  @override
  String get landmark => 'Landmark';

  @override
  String get floor => 'Floor';

  @override
  String get directions => 'Entrance directions';

  @override
  String get atProperty => 'I am at the property';

  @override
  String get atPropertyHint =>
      'Adds your exact location so tenants see exact distances. The point itself is never shown to anyone.';

  @override
  String get gpsAdded => 'Exact location added.';

  @override
  String get gpsRemove => 'Remove exact location';

  @override
  String get gpsFailed => 'We couldn\'t get your location. Distances will be shown as approximate.';

  @override
  String get showFullAddress => 'Show full address to subscribed tenants';

  @override
  String get showFullAddressOff => 'Tenants will see the locality, landmark and “Exact address shared on call”.';

  @override
  String get keyword => 'Top location keyword';

  @override
  String get keywordHint => 'The place name people search for most, e.g. Salt Lake';

  @override
  String get aliases => 'Search aliases';

  @override
  String get aliasesHint => '1 to 5 nearby well-known names people search for';

  @override
  String get aliasAdd => 'Add alias';

  @override
  String get aliasField => 'Alias';

  @override
  String get aliasNote => 'Aliases are moderated. Misleading aliases are removed.';

  @override
  String get nearbyAdd => 'Add a nearby place';

  @override
  String get nearbyName => 'Place name';

  @override
  String get nearbyCategory => 'Category';

  @override
  String get nearbyDistance => 'Distance';

  @override
  String get nearbyLimit => 'Up to 10 places, shown as stated by you.';

  @override
  String get remove => 'Remove';

  @override
  String photosHint(Object max) {
    return '1 to $max photos. Each is reduced on your phone to 100 KB and location data is removed.';
  }

  @override
  String get photoGallery => 'Choose from gallery';

  @override
  String get photoCamera => 'Take a photo';

  @override
  String get photoLabelTitle => 'What does this photo show?';

  @override
  String get photoCover => 'Cover';

  @override
  String get photoMakeCover => 'Make cover';

  @override
  String get photoMoveEarlier => 'Move earlier';

  @override
  String get photoMoveLater => 'Move later';

  @override
  String get photoUploading => 'Uploading…';

  @override
  String photoCompressed(Object kb) {
    return '$kb KB';
  }

  @override
  String get photoTooSmall => 'Photo too small. It must be at least 800 px on the long side.';

  @override
  String get photoCannotReduce =>
      'This photo couldn\'t be reduced to 100 KB without losing quality. Please choose another photo under 100 KB or retake it.';

  @override
  String get photoUnreadable => 'We couldn\'t read this photo. Please choose another.';

  @override
  String get photoChooseAnother => 'Choose another';

  @override
  String get photoRetake => 'Retake';

  @override
  String photoLimit(Object max) {
    return 'You can add up to $max photos.';
  }

  @override
  String get photoUploadFailed => 'Upload failed. Check your connection and try again.';

  @override
  String get bhk => 'BHK or room type';

  @override
  String get roomOptionsHint => 'A PG or hostel is one listing with up to 8 room options.';

  @override
  String get roomOptionAdd => 'Add a room option';

  @override
  String roomOption(Object number) {
    return 'Room option $number';
  }

  @override
  String get sharing => 'Sharing type';

  @override
  String get rentPerPerson => 'Rent per person / month';

  @override
  String get deposit => 'Security deposit';

  @override
  String get beds => 'Available beds';

  @override
  String get facilities => 'Facilities';

  @override
  String get facStudyTable => 'Study table';

  @override
  String get facBalcony => 'Balcony';

  @override
  String get washrooms => 'Washrooms';

  @override
  String get area => 'Built-up area (sq. ft.)';

  @override
  String get floorNumber => 'Floor number';

  @override
  String get totalFloors => 'Total floors';

  @override
  String get age => 'Property age (years)';

  @override
  String get facing => 'Facing';

  @override
  String get amenities => 'Amenities';

  @override
  String get furnishing => 'Furnishing';

  @override
  String get furnishingItems => 'What is provided';

  @override
  String get foodAvailability => 'Food';

  @override
  String get meals => 'Meals';

  @override
  String get diet => 'Diet';

  @override
  String get foodCost => 'Extra cost per month';

  @override
  String get rent => 'Monthly rent';

  @override
  String get rentHelper => '500 to 10,00,000';

  @override
  String get rentRangeError => 'Rent must be between 500 and 10,00,000.';

  @override
  String get depositHelper => '0 to 24 times the rent';

  @override
  String get depositRangeError => 'Deposit must be between 0 and 24 times the rent.';

  @override
  String get depositTerms => 'Deposit refund conditions';

  @override
  String get advanceMonths => 'Advance rent (months)';

  @override
  String get firstMonth => 'First month\'s rent payable at move-in';

  @override
  String get maintenance => 'Maintenance included in rent';

  @override
  String get maintenanceAmount => 'Maintenance per month';

  @override
  String get electricity => 'Electricity included in rent';

  @override
  String get electricityNote => 'How is electricity charged?';

  @override
  String get electricityNoteHint => 'Separate meter, sub-meter or per-unit rate';

  @override
  String get water => 'Water supply and charges';

  @override
  String get oneTime => 'Other one-time charges';

  @override
  String get negotiable => 'Rent negotiable';

  @override
  String get brokerage => 'Brokerage amount';

  @override
  String get brokerageNote => 'Brokerage method';

  @override
  String get brokerageNoteHint => 'e.g. Half a month\'s rent, payable once';

  @override
  String get brokerageRequired => 'Brokers must disclose the brokerage amount or method on every listing.';

  @override
  String get numberError => 'Enter a whole number.';

  @override
  String get moveInExplain => 'Calculated from what you entered. Tenants see amounts you leave blank as “Not stated”.';

  @override
  String get whoCanStay => 'Who can stay';

  @override
  String get genderFor => 'For';

  @override
  String get ruleCouples => 'Unmarried couples accepted';

  @override
  String get ruleVisitors => 'Visitors allowed';

  @override
  String get ruleOvernight => 'Overnight guests allowed';

  @override
  String get ruleSmoking => 'Smoking allowed';

  @override
  String get ruleAlcohol => 'Alcohol allowed';

  @override
  String get rulePets => 'Pets allowed';

  @override
  String get ruleNonVeg => 'Non-veg cooking allowed';

  @override
  String get ruleOwner => 'Owner lives on premises';

  @override
  String get otherRules => 'Other rules';

  @override
  String get rulesLawful => 'Rules based on religion, caste, community or similar are not accepted and are removed.';

  @override
  String get access24 => '24-hour access';

  @override
  String get gateOpens => 'Gate opens';

  @override
  String get gateCloses => 'Gate closes';

  @override
  String get gateNotes => 'Late-entry rules and notes';

  @override
  String get pickTime => 'Choose time';

  @override
  String get availableFrom => 'Available from';

  @override
  String get availableFromHint => 'Today to 90 days ahead';

  @override
  String get pickDate => 'Choose date';

  @override
  String get agreementMonths => 'Agreement duration (months, up to 11)';

  @override
  String get lockIn => 'Lock-in period (months)';

  @override
  String get notice => 'Notice period (days)';

  @override
  String get callWindow => 'Best time to call';

  @override
  String get callWindowHint => 'e.g. Call 9 am to 8 pm. WhatsApp is always available.';

  @override
  String get description => 'Describe the home';

  @override
  String get descriptionHint =>
      'Light, neighbourhood, what makes it comfortable. Phone numbers, emails and links are removed automatically.';

  @override
  String issueLabel(String issue) {
    String _temp0 = intl.Intl.selectLogic(issue, {
      'categoryMissing': 'Choose the property type.',
      'categoryNotAllowed': 'Tenants can post Room / Roommate only.',
      'nameMissing': 'Enter the property name.',
      'nameTooLong': 'The name can be up to 80 characters.',
      'addressMissing': 'Enter the full address.',
      'pincodeInvalid': 'Enter a valid 6-digit PIN code.',
      'localityMissing': 'Choose or enter the locality.',
      'keywordMissing': 'Enter the top location keyword.',
      'aliasesMissing': 'Add at least one search alias.',
      'tooManyAliases': 'Keep up to 5 aliases.',
      'aliasTooLong': 'Each alias can be up to 40 characters.',
      'tooManyNearby': 'Keep up to 10 nearby places.',
      'photoMissing': 'Add at least one photo.',
      'tooManyPhotos': 'Too many photos.',
      'roomTypeMissing': 'Choose the BHK or room type.',
      'roomOptionMissing': 'Add at least one room option.',
      'roomOptionIncomplete': 'Complete the sharing type, rent and deposit of every room option.',
      'tooManyRoomOptions': 'Keep up to 8 room options.',
      'furnishingMissing': 'Choose the furnishing level.',
      'rentMissing': 'Enter the monthly rent.',
      'rentOutOfRange': 'Rent must be between 500 and 10,00,000.',
      'depositMissing': 'Enter the security deposit (0 if none).',
      'depositOutOfRange': 'Deposit must be between 0 and 24 times the rent.',
      'electricityMissing': 'Say whether electricity is included.',
      'brokerageMissing': 'Disclose your brokerage amount or method.',
      'whoCanStayMissing': 'Choose who can stay.',
      'gateMissing': 'Answer 24-hour access, or give the gate timings.',
      'availableFromMissing': 'Choose the available-from date.',
      'availableFromOutOfRange': 'Available from must be today to 90 days ahead.',
      'agreementTooLong': 'The agreement can be at most 11 months.',
      'descriptionTooLong': 'The description can be up to 2,000 characters.',
      'other': 'Please check this section.',
    });
    return '$_temp0';
  }

  @override
  String get reviewTitle => 'Review your listing';

  @override
  String get freePreviewTitle => 'Free preview';

  @override
  String get freePreviewBody => 'This is all that guests and tenants without a plan can see.';

  @override
  String get fullPreviewTitle => 'What subscribed tenants see';

  @override
  String get continueToSign => 'Continue to declaration';

  @override
  String get needPlanTitle => 'A publisher plan is needed to submit';

  @override
  String get needPlanBody =>
      'One plan covers unlimited properties. Its days start only when your first listing goes live.';

  @override
  String get choosePlan => 'Choose a plan';

  @override
  String get declarationTitle => 'Property Listing Declaration';

  @override
  String declarationVersion(Object version, Object role) {
    return 'Version $version for $role';
  }

  @override
  String get declarationCommon => 'I confirm that:';

  @override
  String get typedName => 'Type your full name';

  @override
  String typedNameHelper(Object name) {
    return 'It must match the name on your account: $name';
  }

  @override
  String get nameMismatch => 'This does not match the name on your account.';

  @override
  String get signatureTitle => 'Draw your signature';

  @override
  String get signatureHint => 'Sign here with your finger';

  @override
  String get signatureClear => 'Clear';

  @override
  String get signatureMissing => 'Please draw your signature.';

  @override
  String get agree => 'I agree to this declaration';

  @override
  String get agreeMissing => 'Please tick to agree.';

  @override
  String get signatureLegal =>
      'A drawn signature is your electronic record of this declaration. It is not an Aadhaar e-Sign or digital signature certificate.';

  @override
  String get submit => 'Sign and submit';

  @override
  String get submittedTitle => 'Listing submitted';

  @override
  String get submittedBody =>
      'It is now Pending review. Automatic checks are running and you will be notified when it goes live.';

  @override
  String get viewListings => 'View my listings';

  @override
  String get listingsTitle => 'Listings';

  @override
  String get roommateTitle => 'My roommate listings';

  @override
  String get postProperty => 'Post property';

  @override
  String get listingsEmptyTitle => 'Post your first property';

  @override
  String get listingsEmptyBody => 'A rich listing with good photos brings better leads. Your draft saves as you go.';

  @override
  String get untitled => 'Untitled draft';

  @override
  String get statViews => 'Views';

  @override
  String get statSaves => 'Saves';

  @override
  String get statTaps => 'Number taps';

  @override
  String get statTags => 'Tags';

  @override
  String get confirmAvailable => 'Still available';

  @override
  String get confirmedToast => 'Thanks. Your listing is confirmed as available.';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get markRented => 'Mark rented';

  @override
  String get relist => 'Relist';

  @override
  String get deleteTitle => 'Delete this listing?';

  @override
  String get deleteBody => 'The listing, its photos and its reviews are deleted. This cannot be undone.';

  @override
  String get deleted => 'Listing deleted.';

  @override
  String bedsFor(Object option) {
    return 'Beds: $option';
  }

  @override
  String get notConfirmedBanner => 'Please confirm this home is still available, or it will be paused.';

  @override
  String get planExpiredBanner => 'Your plan has ended. Renew to restore this listing before it is deleted.';

  @override
  String get rejectedBanner => 'This listing was rejected and can only be deleted.';

  @override
  String get renew => 'Renew plan';

  @override
  String get liveTitle => 'Your listing is live';

  @override
  String liveBody(Object name) {
    return '“$name” is now visible to tenants across BricksMela.';
  }

  @override
  String get liveShare => 'Copy share link';

  @override
  String get linkCopied => 'Link copied';

  @override
  String get nearbyPickHint => 'Pick from the list, or type a new place';

  @override
  String get nearbyFromList => 'From the BricksMela place list.';

  @override
  String get nearbyTyped => 'A new place: shown as you typed it, and sent to our team to add to the list.';

  @override
  String get documentsTitle => 'Send documents';

  @override
  String get documentsSend => 'Send documents';

  @override
  String get documentsAsked => 'Documents requested';

  @override
  String get documentsAskedDefault => 'Our moderator needs a supporting document to finish the review.';

  @override
  String get documentsNone => 'Nothing sent yet.';

  @override
  String documentItem(Object number) {
    return 'Document $number';
  }

  @override
  String get documentTake => 'Take photo';

  @override
  String get documentChoose => 'Choose photo';

  @override
  String get documentSent => 'Document sent';

  @override
  String get documentTooBig => 'This file is over 5 MB. Please take a closer photo of just the document.';

  @override
  String get documentUnreadable => 'This file can\'t be read. Please choose a photo (JPEG, PNG or WebP).';

  @override
  String get documentsPrivacy =>
      'Only BricksMela moderators see these. They are stored privately and deleted 30 days after the decision.';
}
