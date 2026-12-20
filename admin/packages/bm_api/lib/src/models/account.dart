import 'package:meta/meta.dart';

import 'enums.dart';

/// The signed-in user. One email = one account = one role (BR-04).
@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.role,
    required this.email,
    required this.fullName,
    required this.createdAt,
    this.status = AccountStatus.active,
    this.whatsappNumber,
    this.whatsappVerified = false,
    this.callingNumber,
    this.idVerified = false,
    this.promoConsent = false,
    this.hasPassword = false,
    this.suspensionReason,
    this.suspendedUntil,
    this.pendingLegalVersion,
  });

  final String id;
  final UserRole role;
  final String email;

  /// Used for the signature match on declarations (section 6.2).
  final String fullName;
  final DateTime createdAt;
  final AccountStatus status;

  /// Verified by WhatsApp OTP before it is ever shown or shared (BR-33).
  final String? whatsappNumber;
  final bool whatsappVerified;

  /// A separate calling number verified by SMS (AUTH-04, code ready). Calls go
  /// to it; WhatsApp stays on [whatsappNumber].
  final String? callingNumber;

  /// Passed DigiLocker e-KYC with a matching name (MOD-05, code ready).
  final bool idVerified;
  final bool promoConsent;
  final bool hasPassword;
  final String? suspensionReason;
  final DateTime? suspendedUntil;

  /// Set when a material change to the terms must be accepted before the
  /// user can continue (WEB-03).
  final int? pendingLegalVersion;

  bool get isSuspended => status == AccountStatus.suspended;
  bool get hasVerifiedNumber => whatsappVerified && whatsappNumber != null;

  /// Initials for the premium avatar frame; there are no profile photos.
  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.substring(0, 1);
    final last = parts.length > 1 ? parts.last.substring(0, 1) : '';
    return (first + last).toUpperCase();
  }

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  AppUser copyWith({
    String? fullName,
    String? email,
    String? whatsappNumber,
    bool? whatsappVerified,
    String? callingNumber,
    bool clearCallingNumber = false,
    bool? promoConsent,
    bool clearPendingLegal = false,
  }) => AppUser(
    id: id,
    role: role,
    email: email ?? this.email,
    fullName: fullName ?? this.fullName,
    createdAt: createdAt,
    status: status,
    whatsappNumber: whatsappNumber ?? this.whatsappNumber,
    whatsappVerified: whatsappVerified ?? this.whatsappVerified,
    callingNumber: clearCallingNumber ? null : callingNumber ?? this.callingNumber,
    idVerified: idVerified,
    promoConsent: promoConsent ?? this.promoConsent,
    hasPassword: hasPassword,
    suspensionReason: suspensionReason,
    suspendedUntil: suspendedUntil,
    pendingLegalVersion: clearPendingLegal ? null : pendingLegalVersion,
  );
}

/// e-KYC progress (MOD-05). Only this minimal result is kept on the server.
enum KycStatus { none, pending, verified, nameMismatch, failed }

@immutable
class KycState {
  const KycState({required this.status, this.verifiedAt, this.aadhaarLast4, this.url});

  final KycStatus status;
  final DateTime? verifiedAt;

  /// The last four digits of the masked Aadhaar number.
  final String? aadhaarLast4;

  /// DigiLocker consent page, returned only when a verification starts.
  final Uri? url;
}

/// Sign-up answers (J1). Promotional consent is separate and never pre-ticked.
@immutable
class SignUpRequest {
  const SignUpRequest({
    required this.role,
    required this.email,
    required this.fullName,
    required this.ageConfirmed,
    required this.termsAccepted,
    this.password,
    this.promoConsent = false,
  });

  final UserRole role;
  final String email;
  final String fullName;
  final bool ageConfirmed;
  final bool termsAccepted;
  final String? password;
  final bool promoConsent;
}

/// Per-type push preferences plus the separate promotional opt-in (NOTIF-01,
/// NOTIF-03). Security and payment messages are always sent.
@immutable
class NotificationPrefs {
  const NotificationPrefs({required this.enabled, required this.promotional});

  final Set<NotificationType> enabled;
  final bool promotional;

  NotificationPrefs toggle(NotificationType type) => NotificationPrefs(
    enabled: enabled.contains(type) ? ({...enabled}..remove(type)) : {...enabled, type},
    promotional: promotional,
  );

  NotificationPrefs withPromotional(bool value) => NotificationPrefs(enabled: enabled, promotional: value);
}

@immutable
class TicketMessage {
  const TicketMessage({required this.text, required this.at, required this.fromStaff});
  final String text;
  final DateTime at;
  final bool fromStaff;
}

/// A support ticket category. Staff edit the list without an app release
/// (section 21), so categories are data, not an enum.
@immutable
class TicketCategory {
  const TicketCategory({required this.code, required this.label});
  final String code;
  final String label;

  @override
  bool operator ==(Object other) => other is TicketCategory && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

@immutable
class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.category,
    required this.status,
    required this.createdAt,
    required this.messages,
    this.resolvedAt,
  });

  final String id;

  /// The ticket's category with its current label (it may since have been
  /// switched off for new tickets).
  final TicketCategory category;
  final TicketStatus status;
  final DateTime createdAt;
  final List<TicketMessage> messages;
  final DateTime? resolvedAt;
}

@immutable
class FaqArticle {
  const FaqArticle({required this.id, required this.category, required this.question, required this.answer});
  final String id;
  final String category;
  final String question;
  final String answer;
}

@immutable
class LegalDocument {
  const LegalDocument({
    required this.type,
    required this.version,
    required this.title,
    required this.sections,
    required this.publishedAt,
  });

  final LegalDocType type;
  final int version;
  final String title;

  /// Heading and body pairs, in order.
  final List<({String heading, String body})> sections;
  final DateTime publishedAt;
}

/// A code + label pair from a Super Admin-managed list (amenities,
/// furnishing items). Labels come from the server, not from the app.
@immutable
class CatalogItem {
  const CatalogItem({required this.code, required this.label});
  final String code;
  final String label;
}

@immutable
class Catalog {
  const Catalog({required this.amenities, required this.furnishingItems});

  final List<CatalogItem> amenities;
  final List<CatalogItem> furnishingItems;

  String amenityLabel(String code) => _label(amenities, code);
  String furnishingLabel(String code) => _label(furnishingItems, code);

  static String _label(List<CatalogItem> items, String code) {
    for (final item in items) {
      if (item.code == code) return item.label;
    }
    return code;
  }
}

/// Feature switches and limits the app needs (GET /v1/config). Every feature
/// has a Super Admin control and changes without an app release (BR-31).
@immutable
class AppConfig {
  const AppConfig({
    this.tagEnabled = true,
    this.favouritesEnabled = true,
    this.compareEnabled = true,
    this.reviewsEnabled = true,
    this.roommateListingsEnabled = true,
    this.savedSearchAlertsEnabled = true,
    this.voiceSearchEnabled = true,
    this.priceInsightEnabled = true,
    this.honestSignalsEnabled = true,
    this.promoCodesEnabled = true,
    this.boostEnabled = false,
    this.smsOtpEnabled = false,
    this.ekycEnabled = false,
    this.showNumberPerDay = 40,
    this.tagsPerDay = 20,
    this.detailViewsPerDay = 300,
    this.maxPhotosPerListing = 10,
    this.pausedRetentionDays = 7,
    this.gstRateBasisPoints = 1800,
    this.grievanceOfficerName = '',
    this.grievanceOfficerEmail = '',
    this.supportEmail = 'support@bricksmela.com',
    this.maintenanceMessage,
    this.forceUpdate = false,
  });

  final bool tagEnabled;
  final bool favouritesEnabled;
  final bool compareEnabled;
  final bool reviewsEnabled;
  final bool roommateListingsEnabled;
  final bool savedSearchAlertsEnabled;
  final bool voiceSearchEnabled;
  final bool priceInsightEnabled;
  final bool honestSignalsEnabled;
  final bool promoCodesEnabled;

  // Code ready: built and switched off at launch.
  final bool boostEnabled;
  final bool smsOtpEnabled;
  final bool ekycEnabled;

  // Fair use per tenant per day (BR-13).
  final int showNumberPerDay;
  final int tagsPerDay;
  final int detailViewsPerDay;

  final int maxPhotosPerListing;
  final int pausedRetentionDays;
  final int gstRateBasisPoints;
  final String grievanceOfficerName;
  final String grievanceOfficerEmail;
  final String supportEmail;
  final String? maintenanceMessage;
  final bool forceUpdate;
}

/// The one API error format (section 25.1). Never carries stack traces, SQL
/// or secrets; [fields] maps a field name to its message.
class ApiException implements Exception {
  const ApiException(this.code, {this.message, this.fields = const {}, this.retryAfter, this.requestId});

  final ApiErrorCode code;
  final String? message;
  final Map<String, String> fields;

  /// From the Retry-After header of an HTTP 429.
  final Duration? retryAfter;
  final String? requestId;

  @override
  String toString() => 'ApiException(${code.name})';
}
