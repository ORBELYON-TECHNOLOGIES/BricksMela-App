import '../http/api_client.dart' show Cancel, ReadFrom;
import '../models/account.dart';
import '../models/billing.dart';
import '../models/engagement.dart';
import '../models/enums.dart';
import '../models/listing.dart';
import '../models/listing_views.dart';
import '../models/search.dart';

/// The app's view of the BricksMela REST API (/v1, section 25). Screens depend
/// only on these contracts; the HTTP implementation is in `http/`.
///
/// Reads that take [ReadFrom] are safe to keep on the phone (free-preview data
/// and the user's own listings only): `ReadFrom.cache` answers from the saved
/// copy and throws `CacheMiss` when there is none.
///
/// Every method may throw [ApiException]. Entitlement, role and ownership are
/// always enforced by the server; the app never relies on hidden buttons.

/// Accounts and sign-in (AUTH).
abstract interface class AuthApi {
  /// Restores the signed-in user from the stored refresh token, if any.
  Future<AppUser?> restoreSession();

  /// Starts sign-up: validates the answers and emails a 6-digit code.
  Future<void> startSignUp(SignUpRequest request);

  /// Verifies the email code and creates the account.
  Future<AppUser> completeSignUp(SignUpRequest request, String code);

  Future<void> requestSignInCode(String email);
  Future<AppUser> signInWithCode(String email, String code);
  Future<AppUser> signInWithPassword(String email, String password);

  /// Google sign-in with an ID token the server verifies (audience, issuer,
  /// expiry). Returns null for a Google account that has no BricksMela
  /// account yet: a new Google user still chooses a role (AUTH-03).
  Future<AppUser?> signInWithGoogle(String idToken);

  /// Creates an account for a new Google user with the chosen role.
  Future<AppUser> signUpWithGoogle(SignUpRequest request, String idToken);

  Future<void> requestPasswordReset(String email);
  Future<void> resetPassword(String email, String code, String newPassword);

  /// Signs out this device, or every device.
  Future<void> signOut({bool allDevices = false});

  /// WhatsApp OTP for a number (AUTH-09): 6 digits, 10 minutes, 5 attempts.
  Future<void> requestWhatsAppCode(String number);
  Future<AppUser> confirmWhatsAppCode(String number, String code);

  /// SMS codes (AUTH-04, code ready; only when [AppConfig.smsOtpEnabled]):
  /// sign in with a number verified on an account. Unknown numbers get the
  /// same answer and no code.
  Future<void> requestPhoneSignInCode(String number);
  Future<AppUser> signInWithPhone(String number, String code);

  /// A separate calling number verified by SMS; removing it returns calls to
  /// the WhatsApp number.
  Future<void> requestCallingNumberCode(String number);
  Future<AppUser> confirmCallingNumber(String number, String code);
  Future<AppUser> removeCallingNumber();

  /// DigiLocker e-KYC for publishers (MOD-05, code ready; only when
  /// [AppConfig.ekycEnabled]). [startKyc] returns the consent page to open;
  /// [checkKyc] finishes a pending verification when the user comes back.
  Future<KycState> kycStatus();
  Future<KycState> startKyc();
  Future<KycState> checkKyc();

  /// Emails a code to confirm a sensitive change (name, account deletion).
  Future<void> requestEmailCode();
  Future<AppUser> changeName(String newName, String code);

  /// Change email needs a code from both the old and the new address.
  Future<void> requestEmailChange(String newEmail);
  Future<AppUser> confirmEmailChange(String newEmail, String oldCode, String newCode);

  /// Records acceptance of a material change to the legal documents.
  Future<AppUser> acceptLegal(int version);
}

/// Search, listing details and everything a tenant does with a listing.
abstract interface class ListingApi {
  /// Places for a place picker (the listing form, the search area).
  Future<List<SearchPlace>> suggestPlaces(String query);

  /// The search box, as it is typed: places, and filters read from words
  /// that describe a home. [near] is the search area's ID, whose places lead
  /// among equals. [cancel] gives the read up when another letter is typed.
  Future<SearchSuggestions> suggest(String text, {String? near, Cancel? cancel});

  /// The answer [suggest] already has for these words, if it is still
  /// fresh: shown at once, with no request and no wait.
  SearchSuggestions? suggested(String text, {String? near});
  Future<SearchHelpers> searchHelpers({ReadFrom from = ReadFrom.network});

  /// The search area picker's choices: popular cities and every state.
  Future<SearchRegions> searchRegions({ReadFrom from = ReadFrom.network});
  Future<ParsedQuery> parseQuery(String text);

  /// [position] is sent only for 'Near me' searches.
  /// [cancel] gives the search up when a newer one replaces it.
  Future<SearchPage> search(
    SearchQuery query, {
    String? cursor,
    GeoPoint? position,
    ReadFrom from = ReadFrom.network,
    Cancel? cancel,
  });

  /// Lightweight live count for the filter sheet ('Show 248 homes').
  Future<int> count(SearchQuery query, {GeoPoint? position, Cancel? cancel});

  Future<List<SearchPlace>> recentSearches();
  Future<void> clearRecentSearches();
  Future<List<ListingPreview>> recentlyViewed({ReadFrom from = ReadFrom.network});

  /// The free preview, or the full listing for an active tenant plan and
  /// for the listing's own publisher.
  Future<ListingView> listing(String id);

  /// 'Show number': counted for fair use and owner analytics.
  Future<RevealedContact> revealNumber(String listingId);

  Future<Set<String>> favouriteIds();
  Future<List<ListingPreview>> favourites({ReadFrom from = ReadFrom.network});
  Future<void> setFavourite(String listingId, {required bool favourite});

  /// Compare up to 3 favourites (plan required).
  Future<List<ListingDetails>> compare(List<String> listingIds);

  Future<List<SavedSearch>> savedSearches();
  Future<SavedSearch> saveSearch(SearchQuery query);
  Future<void> deleteSavedSearch(String id);

  Future<TagInfo> tag(TagRequest request);
  Future<void> withdrawTag(String listingId);
  Future<List<TaggedListing>> tagged();

  Future<Review> saveReview(String listingId, {required int stars, required String text});
  Future<void> deleteReview(String listingId);

  Future<void> report({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String note = '',
  });
}

/// A publisher's own listings, dashboard, leads and reviews.
abstract interface class PublisherApi {
  Future<List<PublisherListing>> myListings({ReadFrom from = ReadFrom.network});
  Future<PublisherListing> myListing(String id);

  /// Creates or updates a draft (autosave), or saves an edit to a listing.
  Future<PublisherListing> saveListing(String? id, ListingContent content);
  Future<void> deleteListing(String id);

  /// Uploads one compressed photo (WebP, at most 100 KB) straight to object
  /// storage with a signed URL; photos never pass through the API server
  /// (MEDIA-04). The listing must already exist as a draft.
  Future<ListingPhoto> uploadPhoto(String listingId, List<int> webpBytes, PhotoLabel label);

  /// Documents sent for the listing's current review (PRIV-03).
  Future<List<SentDocument>> documents(String listingId);

  /// Sends one requested document (a photo or a PDF, at most 5 MB) straight
  /// to private storage with a signed URL; the server then checks it.
  Future<SentDocument> sendDocument(String listingId, List<int> bytes, String contentType);

  /// The role-specific declaration the publisher must sign.
  Future<DeclarationText> declaration();

  /// Signs the declaration and submits: the listing becomes Pending Review.
  Future<PublisherListing> submit(String id, DeclarationSignature signature);

  Future<PublisherListing> act(String id, ListingAction action);
  Future<PublisherListing> setBeds(String id, String roomOptionId, int beds);

  Future<DashboardOverview> overview();
  Future<AnalyticsSeries> analytics({required int days, String? listingId});

  Future<List<Review>> reviews();
  Future<Review> replyToReview(String reviewId, String text);

  Future<List<Lead>> leads();
  Future<Lead> updateLead(String id, {LeadStatus? status, Opt<DateTime>? visitAt, String? notes});
}

/// Plans, checkout, subscriptions and invoices (PLAN, PAY).
abstract interface class BillingApi {
  Future<List<Plan>> plans(PlanAudience audience);

  /// Price with GST for a plan and an optional promo code. Throws
  /// [ApiException] with [ApiErrorCode.promoInvalid] and a clear reason for
  /// an invalid, expired or over-used code.
  Future<PriceBreakdown> quote(String planCode, {String? promoCode});

  /// Creates the order; the server decides the amount.
  Future<Order> createOrder(CheckoutRequest request);

  /// Sends the provider's [proof] (when there is one) and returns the order's
  /// server-verified state. Safe to repeat: the app polls this while the
  /// payment is processing, and a plan is never activated from the app's
  /// own success screen (section 4.6).
  Future<Order> confirmOrder(String orderId, {PaymentProof? proof});

  Future<Entitlement?> entitlement(PlanAudience audience);
  Future<Entitlement> setAutoRenew(PlanAudience audience, {required bool enabled});
  Future<List<Invoice>> invoices();

  /// A short-lived link to the invoice or credit note as a PDF.
  Future<Uri> invoicePdf(String invoiceNumber);
}

/// Configuration, catalogue lists, help, legal and privacy.
abstract interface class AccountApi {
  Future<AppConfig> config();
  Future<Catalog> catalog();
  Future<PincodeInfo?> pincode(String pincode);

  Future<NotificationPrefs> notificationPrefs();
  Future<NotificationPrefs> saveNotificationPrefs(NotificationPrefs prefs);

  /// Registers the address push messages for this install are sent to (its
  /// Firebase Installation ID) for the signed-in session (NOTIF-01). The
  /// server keeps one per session and forgets it when the session ends.
  Future<void> registerDevice(String pushToken);

  Future<List<FaqArticle>> faq({String query = ''});
  Future<List<SupportTicket>> tickets();

  /// The categories offered when opening a ticket, in order.
  Future<List<TicketCategory>> ticketCategories();
  Future<SupportTicket> createTicket(TicketCategory category, String message);
  Future<SupportTicket> replyToTicket(String id, String message);

  Future<LegalDocument> legal(LegalDocType type);

  /// Prepares the ZIP of JSON files plus a PDF summary and emails a link
  /// valid for 7 days (DATA-01).
  Future<void> requestDataExport();

  /// Deletes the account after an email code (DATA-02).
  Future<void> deleteAccount(String code);
}

/// The complete backend as one object, for dependency injection.
class BricksMelaApi {
  const BricksMelaApi({
    required this.auth,
    required this.listings,
    required this.publisher,
    required this.billing,
    required this.account,
  });

  final AuthApi auth;
  final ListingApi listings;
  final PublisherApi publisher;
  final BillingApi billing;
  final AccountApi account;
}
