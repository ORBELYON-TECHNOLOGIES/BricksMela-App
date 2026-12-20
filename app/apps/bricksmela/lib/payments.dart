import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_plans/bm_plans.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfsubscriptioncheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsubssession.dart';
import 'package:flutter_cashfree_pg_sdk/api/cftheme/cftheme.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

/// Online payment and Google Play Billing (section 4.2). On Android the user
/// sees both side by side and picks one. Online payments open the checkout of
/// the server's one active gateway: Cashfree now, Razorpay after the move to
/// the company. The app holds no secret keys: the order, amount and session
/// all come from the server, and the result is only evidence for the server
/// to verify.
class StorePaymentGateway implements PaymentGateway {
  StorePaymentGateway();

  static const String _merchantName = 'BricksMela';
  static const String _brandColour = '#1A3790';
  static const Duration _playTimeout = Duration(minutes: 10);

  /// Play purchases waiting to be completed once the server has verified them.
  final Map<String, PurchaseDetails> _pendingPlay = {};

  @override
  List<PaymentChannel> get channels => !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? const [PaymentChannel.googlePlay, PaymentChannel.online]
      : const [];

  @override
  List<String> get onlineGateways => const ['cashfree', 'razorpay'];

  @override
  Future<PaymentOutcome> pay(Order order, AppUser buyer) => switch (order.channel) {
    PaymentChannel.online => switch (order.checkout) {
      final GatewayCheckout c when c.gateway == 'cashfree' => _cashfree(c),
      final GatewayCheckout c when c.gateway == 'razorpay' => _razorpay(order, c, buyer),
      // The server only picks gateways listed in onlineGateways.
      _ => Future.value(const PaymentFailed()),
    },
    PaymentChannel.googlePlay => _googlePlay(order, buyer),
  };

  /// Cashfree's checkout: a one-time order, or a mandate for auto-renew (UPI
  /// Autopay or card) whose authorisation pays the first period. Cashfree
  /// returns no proof: the server asks Cashfree whether it was paid.
  Future<PaymentOutcome> _cashfree(GatewayCheckout checkout) {
    final sessionId = checkout.session;
    final subscriptionId = checkout.subscriptionRef;
    final orderId = checkout.orderRef;
    if (sessionId == null || (subscriptionId == null && orderId == null)) return Future.value(const PaymentFailed());

    final completer = Completer<PaymentOutcome>();
    void finish(PaymentOutcome outcome) {
      if (!completer.isCompleted) completer.complete(outcome);
    }

    try {
      final environment = checkout.sandbox ? CFEnvironment.SANDBOX : CFEnvironment.PRODUCTION;
      final theme = CFThemeBuilder()
          .setNavigationBarBackgroundColorColor(_brandColour)
          .setButtonBackgroundColor(_brandColour)
          .build();
      final CFPayment payment = subscriptionId != null
          ? CFSubscriptionPaymentBuilder()
                .setSession(
                  CFSubscriptionSessionBuilder()
                      .setEnvironment(environment)
                      .setSubscriptionId(subscriptionId)
                      .setSubscriptionSessionId(sessionId)
                      .build(),
                )
                .setTheme(theme)
                .build()
          : CFWebCheckoutPaymentBuilder()
                .setSession(
                  CFSessionBuilder()
                      .setEnvironment(environment)
                      .setOrderId(orderId!)
                      .setPaymentSessionId(sessionId)
                      .build(),
                )
                .setTheme(theme)
                .build();
      CFPaymentGatewayService()
        ..setCallback(
          (_) => finish(const PaymentCompleted(PaymentProof.online())),
          (CFErrorResponse error, _) =>
              finish(_cashfreeCancelled(error) ? const PaymentCancelled() : const PaymentFailed()),
        )
        ..doPayment(payment);
    } on Exception {
      finish(const PaymentFailed());
    }
    return completer.future;
  }

  /// The buyer closed Cashfree's checkout. Whether money moved is still
  /// asked of the server, which a webhook or reconciliation settles.
  static bool _cashfreeCancelled(CFErrorResponse error) =>
      '${error.getCode()} ${error.getStatus()}'.toLowerCase().contains('cancel');

  Future<PaymentOutcome> _razorpay(Order order, GatewayCheckout checkout, AppUser buyer) {
    final keyId = checkout.publicKey;
    final subscriptionId = checkout.subscriptionRef;
    final orderId = checkout.orderRef;
    if (keyId == null || (subscriptionId == null && orderId == null)) return Future.value(const PaymentFailed());

    final completer = Completer<PaymentOutcome>();
    void finish(PaymentOutcome outcome) {
      if (!completer.isCompleted) completer.complete(outcome);
    }

    final razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
        final paymentId = r.paymentId;
        final signature = r.signature;
        finish(
          paymentId == null || signature == null
              ? const PaymentFailed()
              : PaymentCompleted(PaymentProof.online(paymentId: paymentId, signature: signature)),
        );
      })
      ..on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
        finish(r.code == Razorpay.PAYMENT_CANCELLED ? const PaymentCancelled() : const PaymentFailed());
      })
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse _) => finish(const PaymentFailed()));
    try {
      razorpay.open({
        'key': keyId,
        // Auto-renew uses a Razorpay Subscription (UPI Autopay / e-mandate).
        if (subscriptionId != null) 'subscription_id': subscriptionId else 'order_id': orderId,
        'amount': order.breakdown.totalPaise,
        'currency': 'INR',
        'name': _merchantName,
        'description': order.plan.code,
        'prefill': {'email': buyer.email, if (buyer.hasVerifiedNumber) 'contact': buyer.whatsappNumber},
        'theme': {'color': _brandColour},
      });
    } on Exception {
      finish(const PaymentFailed());
    }
    return completer.future.whenComplete(razorpay.clear);
  }

  Future<PaymentOutcome> _googlePlay(Order order, AppUser buyer) async {
    final productId = order.playProductId;
    if (productId == null) return const PaymentFailed();
    final store = InAppPurchase.instance;
    try {
      if (!await store.isAvailable()) return const PaymentFailed();
      final lookup = await store.queryProductDetails({productId});
      final product = lookup.productDetails.where((p) => p.id == productId).firstOrNull;
      if (product == null) return const PaymentFailed();

      final completer = Completer<PaymentOutcome>();
      void finish(PaymentOutcome outcome) {
        if (!completer.isCompleted) completer.complete(outcome);
      }

      final subscription = store.purchaseStream.listen((purchases) {
        for (final purchase in purchases.where((p) => p.productID == productId)) {
          switch (purchase.status) {
            case PurchaseStatus.purchased || PurchaseStatus.restored:
              _pendingPlay[order.id] = purchase;
              finish(
                PaymentCompleted(
                  PaymentProof.googlePlay(purchaseToken: purchase.verificationData.serverVerificationData),
                ),
              );
            case PurchaseStatus.canceled:
              finish(const PaymentCancelled());
            case PurchaseStatus.error:
              finish(const PaymentFailed());
            case PurchaseStatus.pending:
              // Slow payment methods: the server completes the order when
              // Google confirms; nothing is activated here.
              break;
          }
        }
      }, onError: (Object _) => finish(const PaymentFailed()));

      // The buyer's account ID ties the purchase to the order on the server.
      final param = PurchaseParam(productDetails: product, applicationUserName: buyer.id);
      final started = order.autoRenew
          ? await store.buyNonConsumable(purchaseParam: param)
          : await store.buyConsumable(purchaseParam: param, autoConsume: false);
      if (!started) finish(const PaymentFailed());
      return await completer.future
          .timeout(_playTimeout, onTimeout: () => const PaymentCancelled())
          .whenComplete(subscription.cancel);
    } on Exception {
      return const PaymentFailed();
    }
  }

  /// Completes the Play purchase only after the server has verified the
  /// purchase token, so an unverified purchase is never acknowledged.
  @override
  Future<void> acknowledge(Order order) async {
    final purchase = _pendingPlay.remove(order.id);
    if (purchase == null || !purchase.pendingCompletePurchase) return;
    try {
      await InAppPurchase.instance.completePurchase(purchase);
    } on Exception {
      // The server also acknowledges through the Play Developer API.
    }
  }
}
