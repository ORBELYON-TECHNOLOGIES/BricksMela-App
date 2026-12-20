import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What happened in the payment provider's own UI.
sealed class PaymentOutcome {
  const PaymentOutcome();
}

/// The provider reports success. This is evidence only: the server verifies
/// it before any plan is activated (section 4.6).
final class PaymentCompleted extends PaymentOutcome {
  const PaymentCompleted(this.proof);
  final PaymentProof proof;
}

final class PaymentCancelled extends PaymentOutcome {
  const PaymentCancelled();
}

final class PaymentFailed extends PaymentOutcome {
  const PaymentFailed();
}

/// Opens a payment gateway's checkout or Google Play Billing for an order the
/// server created. Implemented in the app with the provider SDKs; no secret
/// keys are ever in the app.
abstract interface class PaymentGateway {
  /// Channels this device can pay with, in display order.
  List<PaymentChannel> get channels;

  /// The online gateways whose checkout this app can open ('cashfree',
  /// 'razorpay'). The server uses its one active gateway, and asks for an app
  /// update when it is not listed here.
  List<String> get onlineGateways;

  Future<PaymentOutcome> pay(Order order, AppUser buyer);

  /// Called once the server has verified the payment (Google Play purchases
  /// are completed only then).
  Future<void> acknowledge(Order order);
}

final paymentGatewayProvider = Provider<PaymentGateway>(
  (ref) => throw UnimplementedError('paymentGatewayProvider must be overridden'),
);

final plansProvider = FutureProvider.family<List<Plan>, PlanAudience>(
  (ref, audience) => ref.watch(apiProvider).billing.plans(audience),
);

final invoicesProvider = FutureProvider.autoDispose<List<Invoice>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).billing.invoices();
});

enum CheckoutPhase { idle, creating, paying, confirming, slow, success }

@immutable
class CheckoutState {
  const CheckoutState({this.phase = CheckoutPhase.idle, this.order, this.error, this.notice});

  final CheckoutPhase phase;
  final Order? order;

  /// A failure to show; null while things are going well.
  final Object? error;

  /// Why a finished payment did not start a plan (cancelled, failed, refund).
  final PaymentState? notice;

  bool get busy => phase != CheckoutPhase.idle && phase != CheckoutPhase.success && phase != CheckoutPhase.slow;
}

/// Drives one purchase: create the order, open the provider, then ask the
/// server for the verified result. A plan is never activated from the app's
/// own success callback, a timeout is never treated as a failure, and the
/// same idempotency key is reused on retry so nothing is bought twice.
class CheckoutController extends AutoDisposeNotifier<CheckoutState> {
  /// 'Payment processing' is shown for up to 2 minutes (section 4.2).
  static const Duration processingWindow = Duration(minutes: 2);
  static const Duration _pollEvery = Duration(seconds: 3);

  String? _idempotencyKey;
  String? _keyFor;
  bool _disposed = false;

  @override
  CheckoutState build() {
    ref.onDispose(() => _disposed = true);
    return const CheckoutState();
  }

  BillingApi get _billing => ref.read(apiProvider).billing;

  /// Starts or retries a purchase. [fingerprint] identifies everything the
  /// order is made from (plan, price version, channel, renewal, promo, billing
  /// PIN code, GSTIN); a retry of the same details reuses the order instead
  /// of creating another, and any change makes a new one.
  Future<void> purchase(CheckoutRequest Function(String idempotencyKey) build, {required String fingerprint}) async {
    if (state.busy) return;
    final buyer = ref.read(currentUserProvider);
    if (buyer == null) return;
    if (_keyFor != fingerprint) {
      _keyFor = fingerprint;
      _idempotencyKey = newIdempotencyKey();
    }
    state = const CheckoutState(phase: CheckoutPhase.creating);
    try {
      final order = await _billing.createOrder(build(_idempotencyKey!));
      PaymentProof? proof;
      if (!order.breakdown.isFree && order.state == PaymentState.pending) {
        state = CheckoutState(phase: CheckoutPhase.paying, order: order);
        switch (await ref.read(paymentGatewayProvider).pay(order, buyer)) {
          case PaymentCompleted(proof: final p):
            proof = p;
          case PaymentCancelled():
            state = CheckoutState(order: order, notice: PaymentState.pending);
            return;
          case PaymentFailed():
            state = CheckoutState(order: order, notice: PaymentState.failed);
            return;
        }
      }
      await _confirm(order, proof);
    } on ApiException catch (e) {
      // The server already holds this key with other details: the next
      // attempt must be a new request, not the same refusal again.
      if (e.code == ApiErrorCode.conflict) _keyFor = null;
      if (!_disposed) state = CheckoutState(error: e);
    } catch (error, stack) {
      // Never leave the buyer on a spinner: report it and show a clear error.
      reportError(error, stack);
      if (!_disposed) state = const CheckoutState(error: ApiException(ApiErrorCode.server));
    }
  }

  /// Polls the server-verified state. Network errors keep polling: the
  /// webhook may still complete the order.
  Future<void> _confirm(Order order, PaymentProof? proof) async {
    state = CheckoutState(phase: CheckoutPhase.confirming, order: order);
    final deadline = DateTime.now().add(processingWindow);
    var current = order;
    while (!_disposed) {
      try {
        current = await _billing.confirmOrder(order.id, proof: proof);
      } on ApiException catch (e) {
        if (e.code != ApiErrorCode.network && e.code != ApiErrorCode.server && e.code != ApiErrorCode.rateLimited) {
          if (!_disposed) state = CheckoutState(order: current, error: e);
          return;
        }
      }
      if (_disposed) return;
      if (current.state == PaymentState.success) {
        await ref.read(paymentGatewayProvider).acknowledge(current);
        // The purchase is finished: a later purchase must be a new order.
        _keyFor = null;
        ref.invalidate(entitlementProvider(current.plan.audience));
        ref.invalidate(invoicesProvider);
        if (!_disposed) state = CheckoutState(phase: CheckoutPhase.success, order: current);
        return;
      }
      if (current.state.isSettled) {
        _keyFor = null;
        state = CheckoutState(order: current, notice: current.state);
        return;
      }
      if (DateTime.now().isAfter(deadline)) {
        // Still pending: the server activates the plan when the confirmation
        // arrives (up to 24 hours) and the user is notified.
        state = CheckoutState(phase: CheckoutPhase.slow, order: current);
        return;
      }
      await Future<void>.delayed(_pollEvery);
    }
  }

  void reset() => state = const CheckoutState();
}

final checkoutProvider = NotifierProvider.autoDispose<CheckoutController, CheckoutState>(CheckoutController.new);
