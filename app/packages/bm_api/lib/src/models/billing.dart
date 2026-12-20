import 'package:meta/meta.dart';

import 'enums.dart';

/// A plan at one price version. Prices are set by the Super Admin, versioned
/// and never edited in place (BR-09). Amounts are paise, excluding GST.
@immutable
class Plan {
  const Plan({
    required this.code,
    required this.audience,
    required this.days,
    required this.shownPaise,
    required this.pricePaise,
    required this.priceVersion,
  });

  final String code;
  final PlanAudience audience;
  final int days;

  /// Struck-through reference price (legal sign-off required, section 4).
  final int shownPaise;
  final int pricePaise;
  final int priceVersion;
}

/// The price a buyer sees before paying. Always computed by the server;
/// GST is calculated after the discount (BR-19).
@immutable
class PriceBreakdown {
  const PriceBreakdown({
    required this.basePaise,
    required this.discountPaise,
    required this.gstPaise,
    required this.gstRateBasisPoints,
    required this.shownTotalPaise,
    required this.days,
    this.extraDays = 0,
    this.promoCode,
  });

  final int basePaise;
  final int discountPaise;
  final int gstPaise;

  /// 1800 = 18%.
  final int gstRateBasisPoints;

  /// Reference price including GST (354 / 590 at launch).
  final int shownTotalPaise;
  final int days;
  final int extraDays;
  final String? promoCode;

  int get taxablePaise => basePaise - discountPaise;
  int get totalPaise => taxablePaise + gstPaise;

  /// A free trial is a zero order: no tax invoice and no later charge.
  bool get isFree => totalPaise == 0;
}

/// The server's record that a user has a plan: the single source for
/// 'has an active plan'.
@immutable
class Entitlement {
  const Entitlement({
    required this.audience,
    required this.status,
    required this.planDays,
    required this.autoRenew,
    this.startsAt,
    this.endsAt,
    this.renewalPricePaise,
  });

  final PlanAudience audience;
  final EntitlementStatus status;
  final int planDays;
  final bool autoRenew;

  /// Null while a publisher plan waits for its first live listing.
  final DateTime? startsAt;

  /// 11:59:59 pm IST on the plan's last day (BR-14).
  final DateTime? endsAt;

  /// The price the user agreed to; unchanged by later price changes (BR-09).
  final int? renewalPricePaise;

  bool get isActive => status == EntitlementStatus.active;
  bool get isWaiting => status == EntitlementStatus.waiting;

  /// Whole days left, counting today; 0 once ended.
  int daysLeft(DateTime now) {
    final end = endsAt;
    if (end == null || !isActive || !end.isAfter(now)) return 0;
    return end.difference(now).inHours ~/ 24 + 1;
  }

  Entitlement copyWith({bool? autoRenew}) => Entitlement(
    audience: audience,
    status: status,
    planDays: planDays,
    autoRenew: autoRenew ?? this.autoRenew,
    startsAt: startsAt,
    endsAt: endsAt,
    renewalPricePaise: renewalPricePaise,
  );
}

/// Everything the buyer chooses at checkout. The amount is never sent by
/// the app: the server creates the order and decides the price (PAY-01).
@immutable
class CheckoutRequest {
  const CheckoutRequest({
    required this.planCode,
    required this.channel,
    required this.autoRenew,
    required this.idempotencyKey,
    this.gateways = const [],
    this.billingPincode,
    this.promoCode,
    this.gstin,
  });

  final String planCode;
  final PaymentChannel channel;
  final bool autoRenew;

  /// The payment gateways whose checkout this app can open (online only).
  /// The server picks one of them and never one the app cannot open.
  final List<String> gateways;

  /// Place of supply for BricksMela's GST invoice. Online payments only: for
  /// Google Play, Google is the seller of record and issues the receipt.
  final String? billingPincode;

  /// Retried purchases must reuse the key so a plan is never bought twice.
  final String idempotencyKey;
  final String? promoCode;
  final String? gstin;
}

@immutable
class Order {
  const Order({
    required this.id,
    required this.plan,
    required this.breakdown,
    required this.channel,
    required this.autoRenew,
    required this.state,
    required this.createdAt,
    this.gateway,
    this.checkout,
    this.playProductId,
  });

  final String id;
  final Plan plan;
  final PriceBreakdown breakdown;
  final PaymentChannel channel;
  final bool autoRenew;
  final PaymentState state;
  final DateTime createdAt;

  /// The gateway that takes the payment ('cashfree', 'razorpay', 'googlePlay'); none
  /// for a free order.
  final String? gateway;

  /// What the app opens to pay online (none for Google Play or free orders).
  final GatewayCheckout? checkout;
  final String? playProductId;
}

/// The payment screen the server opened at a gateway for an order. Only
/// public identifiers: secrets never reach the app (PAY-01).
@immutable
class GatewayCheckout {
  const GatewayCheckout({
    required this.gateway,
    this.orderRef,
    this.subscriptionRef,
    this.publicKey,
    this.session,
    this.sandbox = false,
  });

  final String gateway;

  /// The gateway's order, for a one-time payment.
  final String? orderRef;

  /// The gateway's subscription, for auto-renew (UPI Autopay / e-mandate).
  final String? subscriptionRef;

  /// The gateway's public key for its checkout (Razorpay key ID).
  final String? publicKey;

  /// A payment session token, for gateways whose checkout opens with one
  /// (Cashfree).
  final String? session;

  /// Open the gateway's test checkout (the server is on its sandbox).
  final bool sandbox;
}

/// What the payment provider returned to the app. It is only evidence for
/// the server to verify; it never activates a plan by itself (section 4.6).
@immutable
class PaymentProof {
  /// What an online checkout returned. Some gateways return nothing to
  /// check (Cashfree): the server then asks the gateway directly.
  const PaymentProof.online({this.paymentId, this.signature}) : playPurchaseToken = null;

  const PaymentProof.googlePlay({required String purchaseToken})
    : playPurchaseToken = purchaseToken,
      paymentId = null,
      signature = null;

  final String? paymentId;
  final String? signature;
  final String? playPurchaseToken;
}

/// GST tax invoice or credit note for an online payment (section 4.5).
@immutable
class Invoice {
  const Invoice({
    required this.number,
    required this.issuedAt,
    required this.description,
    required this.buyerName,
    required this.placeOfSupply,
    required this.sacCode,
    required this.taxablePaise,
    required this.cgstPaise,
    required this.sgstPaise,
    required this.igstPaise,
    this.buyerGstin,
    this.isCreditNote = false,
  });

  /// BM/2026-27/000001: sequential per financial year, no gaps.
  final String number;
  final DateTime issuedAt;
  final String description;
  final String buyerName;
  final String? buyerGstin;
  final String placeOfSupply;
  final String sacCode;
  final int taxablePaise;
  final int cgstPaise;
  final int sgstPaise;
  final int igstPaise;
  final bool isCreditNote;

  int get totalPaise => taxablePaise + cgstPaise + sgstPaise + igstPaise;
}
