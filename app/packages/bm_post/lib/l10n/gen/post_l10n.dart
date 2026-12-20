import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'post_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of PostL10n
/// returned by `PostL10n.of(context)`.
///
/// Applications need to include `PostL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/post_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: PostL10n.localizationsDelegates,
///   supportedLocales: PostL10n.supportedLocales,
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
/// be consistent with the languages listed in the PostL10n.supportedLocales
/// property.
abstract class PostL10n {
  PostL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static PostL10n of(BuildContext context) {
    return Localizations.of<PostL10n>(context, PostL10n)!;
  }

  static const LocalizationsDelegate<PostL10n> delegate = _PostL10nDelegate();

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

  /// No description provided for @postTitle.
  ///
  /// In en, this message translates to:
  /// **'Post a property'**
  String get postTitle;

  /// No description provided for @editTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit property'**
  String get editTitle;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} sections complete'**
  String progress(Object done, Object total);

  /// No description provided for @strength.
  ///
  /// In en, this message translates to:
  /// **'Listing strength {percent}%'**
  String strength(Object percent);

  /// No description provided for @strengthHint.
  ///
  /// In en, this message translates to:
  /// **'Photos and optional details raise your listing strength and your place in Best Match.'**
  String get strengthHint;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Draft saved'**
  String get saved;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @savedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. It will sync when you are online.'**
  String get savedOffline;

  /// No description provided for @reviewAndSign.
  ///
  /// In en, this message translates to:
  /// **'Review and sign'**
  String get reviewAndSign;

  /// No description provided for @fixSection.
  ///
  /// In en, this message translates to:
  /// **'Complete section {number}: {title}'**
  String fixSection(Object number, Object title);

  /// No description provided for @editNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'You changed the type, address or search keywords. The listing will go back to Pending review and needs a new signature.'**
  String get editNeedsReview;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @changesSaved.
  ///
  /// In en, this message translates to:
  /// **'Your changes are saved.'**
  String get changesSaved;

  /// No description provided for @s1.
  ///
  /// In en, this message translates to:
  /// **'Identity and address'**
  String get s1;

  /// No description provided for @s2.
  ///
  /// In en, this message translates to:
  /// **'Search keywords'**
  String get s2;

  /// No description provided for @s3.
  ///
  /// In en, this message translates to:
  /// **'Nearby places'**
  String get s3;

  /// No description provided for @s4.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get s4;

  /// No description provided for @s5.
  ///
  /// In en, this message translates to:
  /// **'Rooms and specifications'**
  String get s5;

  /// No description provided for @s6.
  ///
  /// In en, this message translates to:
  /// **'Furnishing'**
  String get s6;

  /// No description provided for @s7.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get s7;

  /// No description provided for @s8.
  ///
  /// In en, this message translates to:
  /// **'Rent and charges'**
  String get s8;

  /// No description provided for @s9.
  ///
  /// In en, this message translates to:
  /// **'Move-in cost'**
  String get s9;

  /// No description provided for @s10.
  ///
  /// In en, this message translates to:
  /// **'House rules and who can stay'**
  String get s10;

  /// No description provided for @s11.
  ///
  /// In en, this message translates to:
  /// **'Gate timings'**
  String get s11;

  /// No description provided for @s12.
  ///
  /// In en, this message translates to:
  /// **'Rental terms'**
  String get s12;

  /// No description provided for @s13.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get s13;

  /// No description provided for @s14.
  ///
  /// In en, this message translates to:
  /// **'Review and sign'**
  String get s14;

  /// No description provided for @propertyType.
  ///
  /// In en, this message translates to:
  /// **'Property type'**
  String get propertyType;

  /// No description provided for @tenantRoommateOnly.
  ///
  /// In en, this message translates to:
  /// **'Tenants can post Room / Roommate listings for a room they rent.'**
  String get tenantRoommateOnly;

  /// No description provided for @propertyName.
  ///
  /// In en, this message translates to:
  /// **'Property or building name'**
  String get propertyName;

  /// No description provided for @pincode.
  ///
  /// In en, this message translates to:
  /// **'PIN code'**
  String get pincode;

  /// No description provided for @pincodeUnknown.
  ///
  /// In en, this message translates to:
  /// **'We don\'t have this PIN code yet. Check it and try again.'**
  String get pincodeUnknown;

  /// No description provided for @locality.
  ///
  /// In en, this message translates to:
  /// **'Locality'**
  String get locality;

  /// No description provided for @cityStateAuto.
  ///
  /// In en, this message translates to:
  /// **'{city}, {district}, {state}'**
  String cityStateAuto(Object city, Object district, Object state);

  /// No description provided for @fullAddress.
  ///
  /// In en, this message translates to:
  /// **'Full address'**
  String get fullAddress;

  /// No description provided for @street.
  ///
  /// In en, this message translates to:
  /// **'Street'**
  String get street;

  /// No description provided for @landmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark'**
  String get landmark;

  /// No description provided for @floor.
  ///
  /// In en, this message translates to:
  /// **'Floor'**
  String get floor;

  /// No description provided for @directions.
  ///
  /// In en, this message translates to:
  /// **'Entrance directions'**
  String get directions;

  /// No description provided for @atProperty.
  ///
  /// In en, this message translates to:
  /// **'I am at the property'**
  String get atProperty;

  /// No description provided for @atPropertyHint.
  ///
  /// In en, this message translates to:
  /// **'Adds your exact location so tenants see exact distances. The point itself is never shown to anyone.'**
  String get atPropertyHint;

  /// No description provided for @gpsAdded.
  ///
  /// In en, this message translates to:
  /// **'Exact location added.'**
  String get gpsAdded;

  /// No description provided for @gpsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove exact location'**
  String get gpsRemove;

  /// No description provided for @gpsFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t get your location. Distances will be shown as approximate.'**
  String get gpsFailed;

  /// No description provided for @showFullAddress.
  ///
  /// In en, this message translates to:
  /// **'Show full address to subscribed tenants'**
  String get showFullAddress;

  /// No description provided for @showFullAddressOff.
  ///
  /// In en, this message translates to:
  /// **'Tenants will see the locality, landmark and “Exact address shared on call”.'**
  String get showFullAddressOff;

  /// No description provided for @keyword.
  ///
  /// In en, this message translates to:
  /// **'Top location keyword'**
  String get keyword;

  /// No description provided for @keywordHint.
  ///
  /// In en, this message translates to:
  /// **'The place name people search for most, e.g. Salt Lake'**
  String get keywordHint;

  /// No description provided for @aliases.
  ///
  /// In en, this message translates to:
  /// **'Search aliases'**
  String get aliases;

  /// No description provided for @aliasesHint.
  ///
  /// In en, this message translates to:
  /// **'1 to 5 nearby well-known names people search for'**
  String get aliasesHint;

  /// No description provided for @aliasAdd.
  ///
  /// In en, this message translates to:
  /// **'Add alias'**
  String get aliasAdd;

  /// No description provided for @aliasField.
  ///
  /// In en, this message translates to:
  /// **'Alias'**
  String get aliasField;

  /// No description provided for @aliasNote.
  ///
  /// In en, this message translates to:
  /// **'Aliases are moderated. Misleading aliases are removed.'**
  String get aliasNote;

  /// No description provided for @nearbyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a nearby place'**
  String get nearbyAdd;

  /// No description provided for @nearbyName.
  ///
  /// In en, this message translates to:
  /// **'Place name'**
  String get nearbyName;

  /// No description provided for @nearbyCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get nearbyCategory;

  /// No description provided for @nearbyDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get nearbyDistance;

  /// No description provided for @nearbyLimit.
  ///
  /// In en, this message translates to:
  /// **'Up to 10 places, shown as stated by you.'**
  String get nearbyLimit;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @photosHint.
  ///
  /// In en, this message translates to:
  /// **'1 to {max} photos. Each is reduced on your phone to 100 KB and location data is removed.'**
  String photosHint(Object max);

  /// No description provided for @photoGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get photoGallery;

  /// No description provided for @photoCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoCamera;

  /// No description provided for @photoLabelTitle.
  ///
  /// In en, this message translates to:
  /// **'What does this photo show?'**
  String get photoLabelTitle;

  /// No description provided for @photoCover.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get photoCover;

  /// No description provided for @photoMakeCover.
  ///
  /// In en, this message translates to:
  /// **'Make cover'**
  String get photoMakeCover;

  /// No description provided for @photoMoveEarlier.
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get photoMoveEarlier;

  /// No description provided for @photoMoveLater.
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get photoMoveLater;

  /// No description provided for @photoUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading…'**
  String get photoUploading;

  /// No description provided for @photoCompressed.
  ///
  /// In en, this message translates to:
  /// **'{kb} KB'**
  String photoCompressed(Object kb);

  /// No description provided for @photoTooSmall.
  ///
  /// In en, this message translates to:
  /// **'Photo too small. It must be at least 800 px on the long side.'**
  String get photoTooSmall;

  /// No description provided for @photoCannotReduce.
  ///
  /// In en, this message translates to:
  /// **'This photo couldn\'t be reduced to 100 KB without losing quality. Please choose another photo under 100 KB or retake it.'**
  String get photoCannotReduce;

  /// No description provided for @photoUnreadable.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t read this photo. Please choose another.'**
  String get photoUnreadable;

  /// No description provided for @photoChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another'**
  String get photoChooseAnother;

  /// No description provided for @photoRetake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get photoRetake;

  /// No description provided for @photoLimit.
  ///
  /// In en, this message translates to:
  /// **'You can add up to {max} photos.'**
  String photoLimit(Object max);

  /// No description provided for @photoUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed. Check your connection and try again.'**
  String get photoUploadFailed;

  /// No description provided for @bhk.
  ///
  /// In en, this message translates to:
  /// **'BHK or room type'**
  String get bhk;

  /// No description provided for @roomOptionsHint.
  ///
  /// In en, this message translates to:
  /// **'A PG or hostel is one listing with up to 8 room options.'**
  String get roomOptionsHint;

  /// No description provided for @roomOptionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a room option'**
  String get roomOptionAdd;

  /// No description provided for @roomOption.
  ///
  /// In en, this message translates to:
  /// **'Room option {number}'**
  String roomOption(Object number);

  /// No description provided for @sharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing type'**
  String get sharing;

  /// No description provided for @rentPerPerson.
  ///
  /// In en, this message translates to:
  /// **'Rent per person / month'**
  String get rentPerPerson;

  /// No description provided for @deposit.
  ///
  /// In en, this message translates to:
  /// **'Security deposit'**
  String get deposit;

  /// No description provided for @beds.
  ///
  /// In en, this message translates to:
  /// **'Available beds'**
  String get beds;

  /// No description provided for @facilities.
  ///
  /// In en, this message translates to:
  /// **'Facilities'**
  String get facilities;

  /// No description provided for @facStudyTable.
  ///
  /// In en, this message translates to:
  /// **'Study table'**
  String get facStudyTable;

  /// No description provided for @facBalcony.
  ///
  /// In en, this message translates to:
  /// **'Balcony'**
  String get facBalcony;

  /// No description provided for @washrooms.
  ///
  /// In en, this message translates to:
  /// **'Washrooms'**
  String get washrooms;

  /// No description provided for @area.
  ///
  /// In en, this message translates to:
  /// **'Built-up area (sq. ft.)'**
  String get area;

  /// No description provided for @floorNumber.
  ///
  /// In en, this message translates to:
  /// **'Floor number'**
  String get floorNumber;

  /// No description provided for @totalFloors.
  ///
  /// In en, this message translates to:
  /// **'Total floors'**
  String get totalFloors;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Property age (years)'**
  String get age;

  /// No description provided for @facing.
  ///
  /// In en, this message translates to:
  /// **'Facing'**
  String get facing;

  /// No description provided for @amenities.
  ///
  /// In en, this message translates to:
  /// **'Amenities'**
  String get amenities;

  /// No description provided for @furnishing.
  ///
  /// In en, this message translates to:
  /// **'Furnishing'**
  String get furnishing;

  /// No description provided for @furnishingItems.
  ///
  /// In en, this message translates to:
  /// **'What is provided'**
  String get furnishingItems;

  /// No description provided for @foodAvailability.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get foodAvailability;

  /// No description provided for @meals.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get meals;

  /// No description provided for @diet.
  ///
  /// In en, this message translates to:
  /// **'Diet'**
  String get diet;

  /// No description provided for @foodCost.
  ///
  /// In en, this message translates to:
  /// **'Extra cost per month'**
  String get foodCost;

  /// No description provided for @rent.
  ///
  /// In en, this message translates to:
  /// **'Monthly rent'**
  String get rent;

  /// No description provided for @rentHelper.
  ///
  /// In en, this message translates to:
  /// **'500 to 10,00,000'**
  String get rentHelper;

  /// No description provided for @rentRangeError.
  ///
  /// In en, this message translates to:
  /// **'Rent must be between 500 and 10,00,000.'**
  String get rentRangeError;

  /// No description provided for @depositHelper.
  ///
  /// In en, this message translates to:
  /// **'0 to 24 times the rent'**
  String get depositHelper;

  /// No description provided for @depositRangeError.
  ///
  /// In en, this message translates to:
  /// **'Deposit must be between 0 and 24 times the rent.'**
  String get depositRangeError;

  /// No description provided for @depositTerms.
  ///
  /// In en, this message translates to:
  /// **'Deposit refund conditions'**
  String get depositTerms;

  /// No description provided for @advanceMonths.
  ///
  /// In en, this message translates to:
  /// **'Advance rent (months)'**
  String get advanceMonths;

  /// No description provided for @firstMonth.
  ///
  /// In en, this message translates to:
  /// **'First month\'s rent payable at move-in'**
  String get firstMonth;

  /// No description provided for @maintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance included in rent'**
  String get maintenance;

  /// No description provided for @maintenanceAmount.
  ///
  /// In en, this message translates to:
  /// **'Maintenance per month'**
  String get maintenanceAmount;

  /// No description provided for @electricity.
  ///
  /// In en, this message translates to:
  /// **'Electricity included in rent'**
  String get electricity;

  /// No description provided for @electricityNote.
  ///
  /// In en, this message translates to:
  /// **'How is electricity charged?'**
  String get electricityNote;

  /// No description provided for @electricityNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Separate meter, sub-meter or per-unit rate'**
  String get electricityNoteHint;

  /// No description provided for @water.
  ///
  /// In en, this message translates to:
  /// **'Water supply and charges'**
  String get water;

  /// No description provided for @oneTime.
  ///
  /// In en, this message translates to:
  /// **'Other one-time charges'**
  String get oneTime;

  /// No description provided for @negotiable.
  ///
  /// In en, this message translates to:
  /// **'Rent negotiable'**
  String get negotiable;

  /// No description provided for @brokerage.
  ///
  /// In en, this message translates to:
  /// **'Brokerage amount'**
  String get brokerage;

  /// No description provided for @brokerageNote.
  ///
  /// In en, this message translates to:
  /// **'Brokerage method'**
  String get brokerageNote;

  /// No description provided for @brokerageNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Half a month\'s rent, payable once'**
  String get brokerageNoteHint;

  /// No description provided for @brokerageRequired.
  ///
  /// In en, this message translates to:
  /// **'Brokers must disclose the brokerage amount or method on every listing.'**
  String get brokerageRequired;

  /// No description provided for @numberError.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number.'**
  String get numberError;

  /// No description provided for @moveInExplain.
  ///
  /// In en, this message translates to:
  /// **'Calculated from what you entered. Tenants see amounts you leave blank as “Not stated”.'**
  String get moveInExplain;

  /// No description provided for @whoCanStay.
  ///
  /// In en, this message translates to:
  /// **'Who can stay'**
  String get whoCanStay;

  /// No description provided for @genderFor.
  ///
  /// In en, this message translates to:
  /// **'For'**
  String get genderFor;

  /// No description provided for @ruleCouples.
  ///
  /// In en, this message translates to:
  /// **'Unmarried couples accepted'**
  String get ruleCouples;

  /// No description provided for @ruleVisitors.
  ///
  /// In en, this message translates to:
  /// **'Visitors allowed'**
  String get ruleVisitors;

  /// No description provided for @ruleOvernight.
  ///
  /// In en, this message translates to:
  /// **'Overnight guests allowed'**
  String get ruleOvernight;

  /// No description provided for @ruleSmoking.
  ///
  /// In en, this message translates to:
  /// **'Smoking allowed'**
  String get ruleSmoking;

  /// No description provided for @ruleAlcohol.
  ///
  /// In en, this message translates to:
  /// **'Alcohol allowed'**
  String get ruleAlcohol;

  /// No description provided for @rulePets.
  ///
  /// In en, this message translates to:
  /// **'Pets allowed'**
  String get rulePets;

  /// No description provided for @ruleNonVeg.
  ///
  /// In en, this message translates to:
  /// **'Non-veg cooking allowed'**
  String get ruleNonVeg;

  /// No description provided for @ruleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner lives on premises'**
  String get ruleOwner;

  /// No description provided for @otherRules.
  ///
  /// In en, this message translates to:
  /// **'Other rules'**
  String get otherRules;

  /// No description provided for @rulesLawful.
  ///
  /// In en, this message translates to:
  /// **'Rules based on religion, caste, community or similar are not accepted and are removed.'**
  String get rulesLawful;

  /// No description provided for @access24.
  ///
  /// In en, this message translates to:
  /// **'24-hour access'**
  String get access24;

  /// No description provided for @gateOpens.
  ///
  /// In en, this message translates to:
  /// **'Gate opens'**
  String get gateOpens;

  /// No description provided for @gateCloses.
  ///
  /// In en, this message translates to:
  /// **'Gate closes'**
  String get gateCloses;

  /// No description provided for @gateNotes.
  ///
  /// In en, this message translates to:
  /// **'Late-entry rules and notes'**
  String get gateNotes;

  /// No description provided for @pickTime.
  ///
  /// In en, this message translates to:
  /// **'Choose time'**
  String get pickTime;

  /// No description provided for @availableFrom.
  ///
  /// In en, this message translates to:
  /// **'Available from'**
  String get availableFrom;

  /// No description provided for @availableFromHint.
  ///
  /// In en, this message translates to:
  /// **'Today to 90 days ahead'**
  String get availableFromHint;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get pickDate;

  /// No description provided for @agreementMonths.
  ///
  /// In en, this message translates to:
  /// **'Agreement duration (months, up to 11)'**
  String get agreementMonths;

  /// No description provided for @lockIn.
  ///
  /// In en, this message translates to:
  /// **'Lock-in period (months)'**
  String get lockIn;

  /// No description provided for @notice.
  ///
  /// In en, this message translates to:
  /// **'Notice period (days)'**
  String get notice;

  /// No description provided for @callWindow.
  ///
  /// In en, this message translates to:
  /// **'Best time to call'**
  String get callWindow;

  /// No description provided for @callWindowHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Call 9 am to 8 pm. WhatsApp is always available.'**
  String get callWindowHint;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Describe the home'**
  String get description;

  /// No description provided for @descriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Light, neighbourhood, what makes it comfortable. Phone numbers, emails and links are removed automatically.'**
  String get descriptionHint;

  /// No description provided for @issueLabel.
  ///
  /// In en, this message translates to:
  /// **'{issue, select, categoryMissing{Choose the property type.} categoryNotAllowed{Tenants can post Room / Roommate only.} nameMissing{Enter the property name.} nameTooLong{The name can be up to 80 characters.} addressMissing{Enter the full address.} pincodeInvalid{Enter a valid 6-digit PIN code.} localityMissing{Choose or enter the locality.} keywordMissing{Enter the top location keyword.} aliasesMissing{Add at least one search alias.} tooManyAliases{Keep up to 5 aliases.} aliasTooLong{Each alias can be up to 40 characters.} tooManyNearby{Keep up to 10 nearby places.} photoMissing{Add at least one photo.} tooManyPhotos{Too many photos.} roomTypeMissing{Choose the BHK or room type.} roomOptionMissing{Add at least one room option.} roomOptionIncomplete{Complete the sharing type, rent and deposit of every room option.} tooManyRoomOptions{Keep up to 8 room options.} furnishingMissing{Choose the furnishing level.} rentMissing{Enter the monthly rent.} rentOutOfRange{Rent must be between 500 and 10,00,000.} depositMissing{Enter the security deposit (0 if none).} depositOutOfRange{Deposit must be between 0 and 24 times the rent.} electricityMissing{Say whether electricity is included.} brokerageMissing{Disclose your brokerage amount or method.} whoCanStayMissing{Choose who can stay.} gateMissing{Answer 24-hour access, or give the gate timings.} availableFromMissing{Choose the available-from date.} availableFromOutOfRange{Available from must be today to 90 days ahead.} agreementTooLong{The agreement can be at most 11 months.} descriptionTooLong{The description can be up to 2,000 characters.} other{Please check this section.}}'**
  String issueLabel(String issue);

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review your listing'**
  String get reviewTitle;

  /// No description provided for @freePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Free preview'**
  String get freePreviewTitle;

  /// No description provided for @freePreviewBody.
  ///
  /// In en, this message translates to:
  /// **'This is all that guests and tenants without a plan can see.'**
  String get freePreviewBody;

  /// No description provided for @fullPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'What subscribed tenants see'**
  String get fullPreviewTitle;

  /// No description provided for @continueToSign.
  ///
  /// In en, this message translates to:
  /// **'Continue to declaration'**
  String get continueToSign;

  /// No description provided for @needPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'A publisher plan is needed to submit'**
  String get needPlanTitle;

  /// No description provided for @needPlanBody.
  ///
  /// In en, this message translates to:
  /// **'One plan covers unlimited properties. Its days start only when your first listing goes live.'**
  String get needPlanBody;

  /// No description provided for @choosePlan.
  ///
  /// In en, this message translates to:
  /// **'Choose a plan'**
  String get choosePlan;

  /// No description provided for @declarationTitle.
  ///
  /// In en, this message translates to:
  /// **'Property Listing Declaration'**
  String get declarationTitle;

  /// No description provided for @declarationVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} for {role}'**
  String declarationVersion(Object version, Object role);

  /// No description provided for @declarationCommon.
  ///
  /// In en, this message translates to:
  /// **'I confirm that:'**
  String get declarationCommon;

  /// No description provided for @typedName.
  ///
  /// In en, this message translates to:
  /// **'Type your full name'**
  String get typedName;

  /// No description provided for @typedNameHelper.
  ///
  /// In en, this message translates to:
  /// **'It must match the name on your account: {name}'**
  String typedNameHelper(Object name);

  /// No description provided for @nameMismatch.
  ///
  /// In en, this message translates to:
  /// **'This does not match the name on your account.'**
  String get nameMismatch;

  /// No description provided for @signatureTitle.
  ///
  /// In en, this message translates to:
  /// **'Draw your signature'**
  String get signatureTitle;

  /// No description provided for @signatureHint.
  ///
  /// In en, this message translates to:
  /// **'Sign here with your finger'**
  String get signatureHint;

  /// No description provided for @signatureClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get signatureClear;

  /// No description provided for @signatureMissing.
  ///
  /// In en, this message translates to:
  /// **'Please draw your signature.'**
  String get signatureMissing;

  /// No description provided for @agree.
  ///
  /// In en, this message translates to:
  /// **'I agree to this declaration'**
  String get agree;

  /// No description provided for @agreeMissing.
  ///
  /// In en, this message translates to:
  /// **'Please tick to agree.'**
  String get agreeMissing;

  /// No description provided for @signatureLegal.
  ///
  /// In en, this message translates to:
  /// **'A drawn signature is your electronic record of this declaration. It is not an Aadhaar e-Sign or digital signature certificate.'**
  String get signatureLegal;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Sign and submit'**
  String get submit;

  /// No description provided for @submittedTitle.
  ///
  /// In en, this message translates to:
  /// **'Listing submitted'**
  String get submittedTitle;

  /// No description provided for @submittedBody.
  ///
  /// In en, this message translates to:
  /// **'It is now Pending review. Automatic checks are running and you will be notified when it goes live.'**
  String get submittedBody;

  /// No description provided for @viewListings.
  ///
  /// In en, this message translates to:
  /// **'View my listings'**
  String get viewListings;

  /// No description provided for @listingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Listings'**
  String get listingsTitle;

  /// No description provided for @roommateTitle.
  ///
  /// In en, this message translates to:
  /// **'My roommate listings'**
  String get roommateTitle;

  /// No description provided for @postProperty.
  ///
  /// In en, this message translates to:
  /// **'Post property'**
  String get postProperty;

  /// No description provided for @listingsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Post your first property'**
  String get listingsEmptyTitle;

  /// No description provided for @listingsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A rich listing with good photos brings better leads. Your draft saves as you go.'**
  String get listingsEmptyBody;

  /// No description provided for @untitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled draft'**
  String get untitled;

  /// No description provided for @statViews.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get statViews;

  /// No description provided for @statSaves.
  ///
  /// In en, this message translates to:
  /// **'Saves'**
  String get statSaves;

  /// No description provided for @statTaps.
  ///
  /// In en, this message translates to:
  /// **'Number taps'**
  String get statTaps;

  /// No description provided for @statTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get statTags;

  /// No description provided for @confirmAvailable.
  ///
  /// In en, this message translates to:
  /// **'Still available'**
  String get confirmAvailable;

  /// No description provided for @confirmedToast.
  ///
  /// In en, this message translates to:
  /// **'Thanks. Your listing is confirmed as available.'**
  String get confirmedToast;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @markRented.
  ///
  /// In en, this message translates to:
  /// **'Mark rented'**
  String get markRented;

  /// No description provided for @relist.
  ///
  /// In en, this message translates to:
  /// **'Relist'**
  String get relist;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this listing?'**
  String get deleteTitle;

  /// No description provided for @deleteBody.
  ///
  /// In en, this message translates to:
  /// **'The listing, its photos and its reviews are deleted. This cannot be undone.'**
  String get deleteBody;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Listing deleted.'**
  String get deleted;

  /// No description provided for @bedsFor.
  ///
  /// In en, this message translates to:
  /// **'Beds: {option}'**
  String bedsFor(Object option);

  /// No description provided for @notConfirmedBanner.
  ///
  /// In en, this message translates to:
  /// **'Please confirm this home is still available, or it will be paused.'**
  String get notConfirmedBanner;

  /// No description provided for @planExpiredBanner.
  ///
  /// In en, this message translates to:
  /// **'Your plan has ended. Renew to restore this listing before it is deleted.'**
  String get planExpiredBanner;

  /// No description provided for @rejectedBanner.
  ///
  /// In en, this message translates to:
  /// **'This listing was rejected and can only be deleted.'**
  String get rejectedBanner;

  /// No description provided for @renew.
  ///
  /// In en, this message translates to:
  /// **'Renew plan'**
  String get renew;

  /// No description provided for @liveTitle.
  ///
  /// In en, this message translates to:
  /// **'Your listing is live'**
  String get liveTitle;

  /// No description provided for @liveBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is now visible to tenants across BricksMela.'**
  String liveBody(Object name);

  /// No description provided for @liveShare.
  ///
  /// In en, this message translates to:
  /// **'Copy share link'**
  String get liveShare;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get linkCopied;

  /// No description provided for @nearbyPickHint.
  ///
  /// In en, this message translates to:
  /// **'Pick from the list, or type a new place'**
  String get nearbyPickHint;

  /// No description provided for @nearbyFromList.
  ///
  /// In en, this message translates to:
  /// **'From the BricksMela place list.'**
  String get nearbyFromList;

  /// No description provided for @nearbyTyped.
  ///
  /// In en, this message translates to:
  /// **'A new place: shown as you typed it, and sent to our team to add to the list.'**
  String get nearbyTyped;

  /// No description provided for @documentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Send documents'**
  String get documentsTitle;

  /// No description provided for @documentsSend.
  ///
  /// In en, this message translates to:
  /// **'Send documents'**
  String get documentsSend;

  /// No description provided for @documentsAsked.
  ///
  /// In en, this message translates to:
  /// **'Documents requested'**
  String get documentsAsked;

  /// No description provided for @documentsAskedDefault.
  ///
  /// In en, this message translates to:
  /// **'Our moderator needs a supporting document to finish the review.'**
  String get documentsAskedDefault;

  /// No description provided for @documentsNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing sent yet.'**
  String get documentsNone;

  /// No description provided for @documentItem.
  ///
  /// In en, this message translates to:
  /// **'Document {number}'**
  String documentItem(Object number);

  /// No description provided for @documentTake.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get documentTake;

  /// No description provided for @documentChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get documentChoose;

  /// No description provided for @documentSent.
  ///
  /// In en, this message translates to:
  /// **'Document sent'**
  String get documentSent;

  /// No description provided for @documentTooBig.
  ///
  /// In en, this message translates to:
  /// **'This file is over 5 MB. Please take a closer photo of just the document.'**
  String get documentTooBig;

  /// No description provided for @documentUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file can\'t be read. Please choose a photo (JPEG, PNG or WebP).'**
  String get documentUnreadable;

  /// No description provided for @documentsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Only BricksMela moderators see these. They are stored privately and deleted 30 days after the decision.'**
  String get documentsPrivacy;
}

class _PostL10nDelegate extends LocalizationsDelegate<PostL10n> {
  const _PostL10nDelegate();

  @override
  Future<PostL10n> load(Locale locale) {
    return SynchronousFuture<PostL10n>(lookupPostL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_PostL10nDelegate old) => false;
}

PostL10n lookupPostL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return PostL10nEn();
  }

  throw FlutterError(
    'PostL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
