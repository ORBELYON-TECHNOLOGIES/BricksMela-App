// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'admin_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AdminL10nEn extends AdminL10n {
  AdminL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'BricksMela Admin';

  @override
  String get poweredBy => 'Powered by ORBELYON TECHNOLOGIES';

  @override
  String get more => 'More';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get confirm => 'Confirm';

  @override
  String get close => 'Close';

  @override
  String get search => 'Search';

  @override
  String get refresh => 'Refresh';

  @override
  String get none => 'None';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get errTitle => 'Something went wrong';

  @override
  String get errNetwork => 'We couldn\'t reach the server. Check your connection and try again.';

  @override
  String get errServer => 'Something went wrong on the server. Please try again.';

  @override
  String get errForbidden => 'You do not have permission to do this.';

  @override
  String get errUnauthorized => 'The email, password or code is not correct.';

  @override
  String get errInvalidCode => 'That code is wrong or has expired.';

  @override
  String get errValidation => 'Please correct the highlighted fields.';

  @override
  String get errRateLimited => 'Too many attempts. Please wait a moment.';

  @override
  String get errNotFound => 'That record no longer exists.';

  @override
  String get errConflict => 'This was changed by someone else. Refresh and try again.';

  @override
  String get configMissingTitle => 'App not configured';

  @override
  String get configMissingBody =>
      'This build has no API address. Build it with --dart-define=BM_ADMIN_API_BASE_URL=https://api.bricksmela.com/admin/v1';

  @override
  String get loginTitle => 'Staff sign in';

  @override
  String get loginSubtitle => 'For BricksMela Super Admins and Admins only.';

  @override
  String get email => 'Email address';

  @override
  String get emailError => 'Enter a valid email address.';

  @override
  String get password => 'Password';

  @override
  String get passwordError => 'Enter your password.';

  @override
  String get showPassword => 'Show or hide password';

  @override
  String get signIn => 'Sign in';

  @override
  String get totpTitle => 'Authenticator code';

  @override
  String get totpBody => 'Enter the 6-digit code from your authenticator app.';

  @override
  String get totpConfirmBody => 'This action needs your authenticator code again.';

  @override
  String get totpLabel => '6-digit code';

  @override
  String get signOut => 'Sign out';

  @override
  String get sessionNote => 'Staff sessions end after 8 hours.';

  @override
  String get superAdmin => 'Super Admin';

  @override
  String get admin => 'Admin';

  @override
  String get noAccessTitle => 'No access';

  @override
  String get noAccessBody => 'Your account has not been given this permission. Ask a Super Admin if you need it.';

  @override
  String featureLabel(String feature) {
    String _temp0 = intl.Intl.selectLogic(feature, {
      'dashboard': 'Dashboard',
      'moderation': 'Moderation',
      'users': 'Users',
      'tickets': 'Support tickets',
      'refunds': 'Refunds',
      'prices': 'Plan prices',
      'promoCodes': 'Promo codes',
      'settings': 'Settings',
      'staff': 'Staff and permissions',
      'audit': 'Audit log',
      'content': 'Content',
      'other': 'Section',
    });
    return '$_temp0';
  }

  @override
  String actionLabel(String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'view': 'View',
      'create': 'Create',
      'edit': 'Edit',
      'approve': 'Approve',
      'delete': 'Delete',
      'other': 'Action',
    });
    return '$_temp0';
  }

  @override
  String roleLabel(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'owner': 'Owner',
      'broker': 'Broker',
      'tenant': 'Tenant',
      'other': 'User',
    });
    return '$_temp0';
  }

  @override
  String accountStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'active': 'Active',
      'suspended': 'Suspended',
      'banned': 'Banned',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String decisionLabel(String decision) {
    String _temp0 = intl.Intl.selectLogic(decision, {
      'approve': 'Approve',
      'requestChanges': 'Request changes',
      'reject': 'Reject',
      'askDocuments': 'Ask for documents',
      'suspend': 'Suspend',
      'banPublisher': 'Ban publisher',
      'other': 'Decide',
    });
    return '$_temp0';
  }

  @override
  String ticketStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'open': 'Open',
      'inProgress': 'In progress',
      'waitingForUser': 'Waiting for user',
      'resolved': 'Resolved',
      'closed': 'Closed',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String refundStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'due': 'Refund due',
      'approved': 'Approved',
      'paid': 'Paid',
      'rejected': 'Rejected',
      'failed': 'Failed',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String promoKindLabel(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'percentOff': 'Percent off',
      'flatOff': 'Flat amount off',
      'extraDays': 'Extra free days',
      'freeTrial': 'Free trial',
      'other': 'Promo',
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
      'liveNotConfirmed': 'Live - not confirmed',
      'pausedNotConfirmed': 'Paused - not confirmed',
      'pausedPlanExpired': 'Paused - plan expired',
      'pausedByPublisher': 'Paused by publisher',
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
  String get kpiNewUsers => 'New users today';

  @override
  String get kpiQueue => 'Moderation queue';

  @override
  String kpiQueueAge(Object hours) {
    return 'Oldest item: $hours h';
  }

  @override
  String get kpiSubscriptions => 'Active subscriptions';

  @override
  String get kpiTags => 'Tags today';

  @override
  String get kpiRevenue => 'Revenue this month';

  @override
  String get kpiRefunds => 'Refunds pending';

  @override
  String get kpiErrors => 'Server error rate';

  @override
  String get listingsByStatus => 'Listings by status';

  @override
  String get revenueByPlan => 'Revenue by plan';

  @override
  String get usersByRole => 'New users by role';

  @override
  String get topCities => 'Top cities';

  @override
  String get queueEmptyTitle => 'The queue is clear';

  @override
  String get queueEmptyBody => 'Every flagged listing has been decided.';

  @override
  String queueAge(Object hours) {
    return 'Waiting $hours h';
  }

  @override
  String get queueTarget => 'Decide within 24 hours. Amber at 12 hours, red at 24.';

  @override
  String get flags => 'Flags';

  @override
  String get noFlags => 'No automatic flags';

  @override
  String submittedBy(Object name, Object role) {
    return '$name ($role)';
  }

  @override
  String get reviewTitle => 'Review listing';

  @override
  String get photos => 'Photos and safety check';

  @override
  String get photoSafe => 'Clear';

  @override
  String photoFlagged(Object reason) {
    return 'Flagged: $reason';
  }

  @override
  String get publisherHistory => 'Publisher history';

  @override
  String historyLine(Object live, Object rejected, Object reports) {
    return '$live live, $rejected rejected, $reports reports';
  }

  @override
  String get duplicates => 'Possible duplicates';

  @override
  String get declaration => 'Signed declaration';

  @override
  String declarationLine(Object version, Object date, Object name) {
    return 'Version $version, signed $date as “$name”';
  }

  @override
  String get declarationHash => 'SHA-256';

  @override
  String get exportPdf => 'Export PDF';

  @override
  String get exportRequested => 'The PDF is being prepared and will open when ready.';

  @override
  String get keyword => 'Top keyword';

  @override
  String get aliases => 'Search aliases';

  @override
  String get description => 'Description';

  @override
  String get decide => 'Decision';

  @override
  String get reasonCode => 'Reason code';

  @override
  String get reasonRequired => 'Choose a reason code.';

  @override
  String get messageToPublisher => 'Message to the publisher';

  @override
  String get decisionSaved => 'Decision recorded. The publisher has been notified.';

  @override
  String get usersSearch => 'Search by name or email';

  @override
  String get usersEmpty => 'No users match your search.';

  @override
  String joined(Object date) {
    return 'Joined $date';
  }

  @override
  String userListings(Object count) {
    return '$count listings';
  }

  @override
  String get suspend7 => 'Suspend 7 days';

  @override
  String get suspend30 => 'Suspend 30 days';

  @override
  String get suspendOpen => 'Suspend until resolved';

  @override
  String get ban => 'Ban permanently';

  @override
  String get reinstate => 'Lift suspension';

  @override
  String get resetSessions => 'Sign out all devices';

  @override
  String get exportData => 'Export user\'s data';

  @override
  String get userActionTitle => 'Reason for this action';

  @override
  String get userActionSaved => 'Done. The user has been notified.';

  @override
  String get banWarning =>
      'A ban removes all listings, ends plans without refund and blocks the email and number forever.';

  @override
  String get readOnlyNote => 'Staff see read-only records. There is no “view as user”.';

  @override
  String get ticketsEmpty => 'No tickets need a reply.';

  @override
  String ticketFrom(Object name, Object category) {
    return '$name  ·  $category';
  }

  @override
  String ticketAge(Object hours) {
    return 'Opened $hours h ago';
  }

  @override
  String get reply => 'Reply';

  @override
  String get replyHint => 'Write a reply to the user';

  @override
  String get markResolved => 'Mark resolved';

  @override
  String get replySent => 'Reply sent.';

  @override
  String get refundsEmpty => 'No refunds are waiting.';

  @override
  String refundLine(Object plan, Object amount) {
    return '$plan  ·  $amount incl. GST';
  }

  @override
  String get refundReason => 'Every listing under this plan was rejected and none went live.';

  @override
  String get approveRefund => 'Approve refund';

  @override
  String get refundApproved => 'Refund approved. It goes back through the original channel with a credit note.';

  @override
  String get pricesNote =>
      'A price change creates a new version. It never changes a past order, and existing auto-renew subscriptions keep their agreed price.';

  @override
  String planLine(Object audience, Object days) {
    return '$audience plan, $days days';
  }

  @override
  String audienceLabel(String audience) {
    String _temp0 = intl.Intl.selectLogic(audience, {
      'publisher': 'Publisher',
      'tenant': 'Tenant',
      'boost': 'Boost',
      'other': 'Plan',
    });
    return '$_temp0';
  }

  @override
  String get price => 'Price (before GST)';

  @override
  String get shownPrice => 'Reference price (before GST)';

  @override
  String priceVersion(Object version) {
    return 'Version $version';
  }

  @override
  String get playSynced => 'Google Play matches';

  @override
  String get playPending => 'Google Play sync pending';

  @override
  String get editPrice => 'Change price';

  @override
  String get priceSaved => 'New price version published.';

  @override
  String get amountError => 'Enter a whole number of rupees.';

  @override
  String get promoNew => 'New promo code';

  @override
  String get promoCode => 'Code';

  @override
  String get promoCodeError => 'Use 4 to 20 letters or digits.';

  @override
  String get promoKind => 'Type';

  @override
  String get promoValue => 'Value (percent, rupees or days)';

  @override
  String get promoTotalLimit => 'Total uses';

  @override
  String get promoPerUser => 'Uses per user';

  @override
  String get promoFirstOnly => 'First purchase only';

  @override
  String promoUsage(Object used, Object limit) {
    return '$used of $limit used';
  }

  @override
  String get promoPause => 'Pause';

  @override
  String get promoResume => 'Resume';

  @override
  String get promoPaused => 'Paused';

  @override
  String get promoActive => 'Active';

  @override
  String get promoSaved => 'Promo code saved.';

  @override
  String get promosEmpty => 'No promo codes yet.';

  @override
  String get promoRazorpayNote =>
      'Promo codes apply to online payments only. One code per order; codes are never combined.';

  @override
  String get settingsNote => 'Every change is audited and takes effect without an app release.';

  @override
  String get settingSaved => 'Setting saved.';

  @override
  String numberError(Object min, Object max) {
    return 'Enter a number between $min and $max.';
  }

  @override
  String get staffNew => 'New Admin';

  @override
  String get staffName => 'Full name';

  @override
  String get staffNameError => 'Enter the full name.';

  @override
  String get staffTemplate => 'Start from a template';

  @override
  String templateLabel(String template) {
    String _temp0 = intl.Intl.selectLogic(template, {
      'moderator': 'Moderator',
      'support': 'Support',
      'finance': 'Finance',
      'custom': 'Custom',
      'other': 'Template',
    });
    return '$_temp0';
  }

  @override
  String get permissions => 'Permissions';

  @override
  String get permissionsNote => 'Grant exactly what this person needs, per feature and per action.';

  @override
  String get staffDisable => 'Disable account';

  @override
  String get staffDisabled => 'Disabled';

  @override
  String get staffDisableNote => 'Disabling revokes this person\'s sessions at once.';

  @override
  String get staffSaved => 'Staff account saved.';

  @override
  String get superAdminNote => 'There are exactly two Super Admin accounts. A third cannot be created.';

  @override
  String get auditSearch => 'Search by staff, action or target';

  @override
  String get auditEmpty => 'No audit entries match.';

  @override
  String auditLine(Object staff, Object date) {
    return '$staff  ·  $date';
  }

  @override
  String auditReason(Object reason) {
    return 'Reason: $reason';
  }

  @override
  String get auditBefore => 'Before';

  @override
  String get auditAfter => 'After';

  @override
  String get auditNote => 'The audit log cannot be edited or deleted.';

  @override
  String get faqNew => 'New article';

  @override
  String get faqQuestion => 'Question';

  @override
  String get faqAnswer => 'Answer';

  @override
  String get faqCategory => 'Category';

  @override
  String get faqPublished => 'Published';

  @override
  String get faqDraft => 'Draft';

  @override
  String get faqSaved => 'Article saved. It appears in the app within a minute.';

  @override
  String get faqEmpty => 'No articles yet.';

  @override
  String get fieldRequired => 'This field is required.';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get deleteConfirm => 'Delete this permanently?';

  @override
  String get deleted => 'Deleted.';

  @override
  String get changePasswordTitle => 'Change your password';

  @override
  String get changePasswordBody => 'Your account has a temporary password. Choose a new one to continue.';

  @override
  String get changePasswordAction => 'Change password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get repeatPassword => 'Repeat new password';

  @override
  String get passwordRule => 'At least 12 characters, and not your email.';

  @override
  String get passwordTooShort => 'Use at least 12 characters.';

  @override
  String get passwordMismatch => 'The passwords do not match.';

  @override
  String get passwordChanged => 'Password changed. Other sessions were signed out.';

  @override
  String get storeProducts => 'Store products';

  @override
  String get playProductId => 'Google Play product ID';

  @override
  String get razorpayPlanId => 'Razorpay plan ID (auto-renew)';

  @override
  String get notSetUp => 'Not set up';

  @override
  String get providersSaved => 'Store products saved';

  @override
  String get providerIdError => 'Use letters, digits, dots, dashes or underscores.';

  @override
  String get markPlaySynced => 'Mark Play price updated';

  @override
  String get markPlaySyncedNote => 'Change the price in the Play Console first, then mark it here.';

  @override
  String get playSyncedSaved => 'Marked as matching Google Play';

  @override
  String get planInactive => 'Inactive until priced';

  @override
  String get contentFaq => 'FAQ';

  @override
  String get contentLegal => 'Legal documents';

  @override
  String get contentWords => 'Word lists';

  @override
  String get contentLocalities => 'Localities';

  @override
  String get contentReasonCodes => 'Reason codes';

  @override
  String get reasonNew => 'New reason code';

  @override
  String get reasonCodeHint => 'Letters and digits, such as saleOrRera. It cannot be changed later.';

  @override
  String get reasonCodeInvalid => 'Start with a letter and use only letters and digits (at most 40).';

  @override
  String get reasonCodeTaken => 'This code already exists.';

  @override
  String get reasonLabel => 'Label shown to the publisher';

  @override
  String get reasonDecision => 'Used for';

  @override
  String get reasonActive => 'Offered to moderators';

  @override
  String get reasonInactive => 'Inactive';

  @override
  String get reasonSaved => 'Reason codes saved';

  @override
  String get reasonEmpty => 'No reason codes yet.';

  @override
  String get moderationListings => 'Listings';

  @override
  String get moderationReports => 'Reports';

  @override
  String get moderationReviews => 'Reviews';

  @override
  String get reportsEmptyTitle => 'No open reports';

  @override
  String get reportsEmptyBody => 'Reports from users appear here.';

  @override
  String get reportUnderReview => 'Hidden until you decide';

  @override
  String get reportTargetListing => 'Listing';

  @override
  String get reportTargetReview => 'Review';

  @override
  String reportReporters(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count reporters', one: '1 reporter');
    return '$_temp0';
  }

  @override
  String reportReasonLabel(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'fake': 'Fake',
      'rented': 'Already rented',
      'wrongDetails': 'Wrong details',
      'wrongLocation': 'Wrong location',
      'duplicate': 'Duplicate',
      'offensive': 'Offensive',
      'brokerNotDisclosed': 'Broker not disclosed',
      'discriminatoryRule': 'Discriminatory rule',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String get reportDismiss => 'Dismiss';

  @override
  String get reportTakeAction => 'Take action';

  @override
  String get reportDismissConfirm => 'No breach found. The item is shown again and every reporter is told.';

  @override
  String get reportActionReviewConfirm => 'The review stays hidden and every reporter is told.';

  @override
  String get reportActionListingTitle => 'Reject this listing';

  @override
  String get reportMessage => 'Message to the publisher (optional)';

  @override
  String get reportDecided => 'Decision saved; reporters told';

  @override
  String reviewsFilterLabel(String filter) {
    String _temp0 = intl.Intl.selectLogic(filter, {
      'attention': 'Needs attention',
      'hidden': 'Hidden',
      'visible': 'Visible',
      'other': 'All',
    });
    return '$_temp0';
  }

  @override
  String get reviewsSearch => 'Search by listing or review text';

  @override
  String get reviewsEmpty => 'No reviews here.';

  @override
  String reviewStateLabel(String state) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'visible': 'Visible',
      'flagged': 'Flagged',
      'hidden': 'Hidden',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String get reviewHide => 'Hide review';

  @override
  String get reviewShow => 'Show review';

  @override
  String get replyHide => 'Hide reply';

  @override
  String get replyShow => 'Show reply';

  @override
  String get reviewReason => 'Reason (kept in the audit log)';

  @override
  String get reviewUpdated => 'Review updated';

  @override
  String get reviewReplyLabel => 'Reply';

  @override
  String get gapsTitle => 'Searches with no results';

  @override
  String get gapsNote => 'Places people searched where nothing was found. Add localities and aliases for them.';

  @override
  String get gapsEmptyTitle => 'No empty searches';

  @override
  String get gapsEmptyBody => 'Every searched place found homes in this period.';

  @override
  String gapsDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: 'Last $days days', one: 'Last day');
    return '$_temp0';
  }

  @override
  String gapsLine(Object zero, Object searches) {
    return '$zero of $searches searches found nothing';
  }

  @override
  String gapsFiltered(Object count) {
    return '$count of them with filters applied';
  }

  @override
  String get trafficTitle => 'Blocked scraping';

  @override
  String get trafficNote =>
      'Accounts, devices and networks blocked for reading listings too fast in the last 30 days. Devices and networks are anonymous.';

  @override
  String get trafficEmptyTitle => 'No blocks';

  @override
  String get trafficEmptyBody => 'No one was blocked in the last 30 days.';

  @override
  String trafficKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'account': 'Account',
      'device': 'Device',
      'network': 'Network',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String trafficBlocks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Blocked $count times',
      one: 'Blocked once',
    );
    return '$_temp0';
  }

  @override
  String trafficEndpoint(String endpoint) {
    String _temp0 = intl.Intl.selectLogic(endpoint, {
      'search': 'Search',
      'details': 'Listing details',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String trafficLast(Object when) {
    return 'Last $when';
  }

  @override
  String get contentTicketCategories => 'Ticket categories';

  @override
  String get ticketCatNew => 'New category';

  @override
  String get ticketCatCode => 'Code';

  @override
  String get ticketCatCodeHint =>
      'Letters and digits starting with a small letter, such as billingQuestion. It cannot be changed later.';

  @override
  String get ticketCatCodeInvalid => 'Start with a small letter and use only letters and digits (at most 40).';

  @override
  String get ticketCatLabel => 'Label shown in the app';

  @override
  String get ticketCatActive => 'Offered in the app';

  @override
  String get ticketCatOtherFixed => 'Always offered: emailed tickets use it.';

  @override
  String get ticketCatSaved => 'Categories saved';

  @override
  String get ticketCatEmpty => 'No categories yet.';

  @override
  String get legalEmpty => 'Nothing published yet. The app and website show these pages once published.';

  @override
  String get legalPublish => 'Publish new version';

  @override
  String legalVersion(Object version, Object date) {
    return 'Version $version, published $date';
  }

  @override
  String legalTypeLabel(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'terms': 'Terms of use',
      'privacy': 'Privacy notice',
      'refund': 'Refund policy',
      'other': 'Document',
    });
    return '$_temp0';
  }

  @override
  String get legalTitle => 'Title';

  @override
  String get legalMaterial => 'Material change: every user must accept it again';

  @override
  String get legalSectionHeading => 'Section heading';

  @override
  String get legalSectionBody => 'Section text';

  @override
  String get legalAddSection => 'Add section';

  @override
  String get legalRemoveSection => 'Remove section';

  @override
  String get legalPublished => 'New version published';

  @override
  String get legalReviewNote => 'Publish only text approved by your legal adviser. Versions are kept and never edited.';

  @override
  String legalSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count sections', one: '1 section');
    return '$_temp0';
  }

  @override
  String get wordsBlocked => 'Blocked phrases (listings)';

  @override
  String get wordsAbusive => 'Abusive words (reviews and replies)';

  @override
  String get wordsHint => 'One phrase per line';

  @override
  String get wordsSaved => 'List saved';

  @override
  String wordsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count phrases',
      one: '1 phrase',
      zero: 'No phrases',
    );
    return '$_temp0';
  }

  @override
  String get localitySearch => 'Search by name, city or PIN code';

  @override
  String get localityNew => 'New locality';

  @override
  String get localityName => 'Locality name';

  @override
  String get city => 'City';

  @override
  String get state => 'State';

  @override
  String get district => 'District';

  @override
  String get pincodesLabel => 'PIN codes, separated by commas';

  @override
  String get pincodesError => 'Each PIN code must be 6 digits and not start with 0.';

  @override
  String get latitude => 'Latitude of the centre';

  @override
  String get longitude => 'Longitude of the centre';

  @override
  String get coordError => 'Enter a point in India.';

  @override
  String get aliasesHint => 'Aliases, one per line (old names, short names, landmarks)';

  @override
  String get localitySaved => 'Locality saved. Search suggestions update within seconds.';

  @override
  String get localityEmpty => 'No localities found.';

  @override
  String localityLine(Object city, Object state, Object pincodes) {
    return '$city, $state - $pincodes';
  }

  @override
  String get costsTitle => 'Monthly costs';

  @override
  String get costsOpen => 'Open';

  @override
  String get costsNote =>
      'Enter each provider\'s cost from its invoice. Usage beside each line is measured by BricksMela.';

  @override
  String get back => 'Back';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get costTotal => 'Total this month';

  @override
  String get costPrevious => 'Previous month';

  @override
  String get costLines => 'Costs by provider';

  @override
  String get costNotEntered => 'Not entered';

  @override
  String get costAmount => 'Amount from the invoice';

  @override
  String get costNote => 'Note (invoice number)';

  @override
  String get costClear => 'Clear this cost';

  @override
  String get costSaved => 'Cost saved.';

  @override
  String costItemLabel(String item) {
    String _temp0 = intl.Intl.selectLogic(item, {
      'vps': 'VPS',
      'r2': 'Cloudflare R2',
      'zeptomail': 'ZeptoMail',
      'firebase': 'Firebase',
      'metaWhatsapp': 'Meta WhatsApp',
      'razorpayFees': 'Razorpay fees',
      'cashfreeFees': 'Cashfree fees',
      'googleFees': 'Google Play fees',
      'msg91': 'MSG91',
      'setu': 'Setu',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String measureStorage(Object photos, Object gb) {
    return '$photos photos, $gb GB';
  }

  @override
  String measureEmails(Object count) {
    return '$count emails sent';
  }

  @override
  String measurePushes(Object count) {
    return '$count pushes sent';
  }

  @override
  String measureWhatsApp(Object codes, Object messages) {
    return '$codes codes, $messages messages';
  }

  @override
  String measureSms(Object codes, Object messages) {
    return '$codes codes, $messages messages';
  }

  @override
  String measureKyc(Object count) {
    return '$count verifications started';
  }

  @override
  String measurePayments(Object count, Object amount) {
    return '$count payments, $amount';
  }

  @override
  String duplicateReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'address': 'Same address',
      'location': 'Same spot, same type',
      'photo': 'Same photo',
      'name': 'Same name',
      'other': 'Similar',
    });
    return '$_temp0';
  }

  @override
  String get duplicateSamePublisher => 'Same publisher';

  @override
  String get duplicateConfirmed => 'Confirmed: same property';

  @override
  String get duplicateSame => 'Same property';

  @override
  String get duplicateSeparate => 'Separate';

  @override
  String get duplicateConfirmedToast => 'Confirmed. Search shows one card with \"Also listed by\".';

  @override
  String get duplicateSeparated => 'Separated. Both listings show on their own again.';

  @override
  String get documentsSent => 'Documents sent by the publisher';

  @override
  String documentItem(Object number) {
    return 'Document $number';
  }

  @override
  String get documentsPrivate => 'Links work for 10 minutes. Documents are deleted 30 days after your decision.';

  @override
  String get contentPlaces => 'Typed places';

  @override
  String get placesHelp =>
      'Nearby places publishers typed that are not in the place list. Add real ones in Localities, then mark them added.';

  @override
  String get placesEmpty => 'Nothing to curate';

  @override
  String get placesEmptyBody => 'Places typed by publishers will appear here.';

  @override
  String placeListings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Typed in $count listings',
      one: 'Typed in 1 listing',
    );
    return '$_temp0';
  }

  @override
  String get placeAdded => 'Added to the list';

  @override
  String get placeDismiss => 'Dismiss';

  @override
  String get placeAddedToast => 'Marked as added';

  @override
  String get placeDismissedToast => 'Dismissed';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundBody => 'This address is not part of the staff panel. It may be mistyped or out of date.';

  @override
  String get openPanel => 'Open the panel';
}
