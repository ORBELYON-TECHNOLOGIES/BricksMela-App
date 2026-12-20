import 'package:bm_api/bm_api.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/core_l10n.dart';
import 'format.dart';

extension CoreL10nContext on BuildContext {
  CoreL10n get core => CoreL10n.of(this);
}

/// A friendly message for any failure. API errors never surface stack traces
/// or server internals; the app shows one clear sentence (section 25.1).
String errorMessage(CoreL10n l, Object error) {
  if (error is! ApiException) return l.errServer;
  return switch (error.code) {
    ApiErrorCode.network => l.errNetwork,
    ApiErrorCode.rateLimited =>
      error.retryAfter == null ? l.errRateLimited : l.errRateLimitedSeconds(error.retryAfter!.inSeconds),
    ApiErrorCode.unauthorized => l.errUnauthorized,
    ApiErrorCode.forbidden => l.errForbidden,
    ApiErrorCode.notFound => l.errNotFound,
    ApiErrorCode.validation => l.errValidation,
    ApiErrorCode.invalidCode => l.errInvalidCode,
    ApiErrorCode.planRequired => l.errPlanRequired,
    ApiErrorCode.numberNotVerified => l.errNumberNotVerified,
    ApiErrorCode.fairUseExceeded => l.errFairUse,
    ApiErrorCode.alreadyTagged => l.errAlreadyTagged,
    ApiErrorCode.nameMismatch => l.errNameMismatch,
    ApiErrorCode.accountSuspended => l.errSuspended,
    ApiErrorCode.integrityFailed => l.errIntegrity,
    ApiErrorCode.promoInvalid => l.errPromo,
    ApiErrorCode.emailInUse => l.errEmailInUse,
    ApiErrorCode.weakPassword => l.errWeakPassword,
    ApiErrorCode.dailyLimit => l.errDailyLimit,
    ApiErrorCode.conflict => l.errConflict,
    ApiErrorCode.server => l.errServer,
  };
}

/// Runs a user action and shows a toast if it fails. Returns the result, or
/// null on failure, so callers can stop without their own try / catch.
Future<T?> guarded<T>(BuildContext context, Future<T> Function() action) async {
  try {
    return await action();
  } on ApiException catch (e) {
    if (context.mounted) BmToast.show(context, errorMessage(context.core, e), tone: BmTone.error);
    return null;
  } catch (error, stack) {
    // Anything unexpected (for example a malformed response) is reported,
    // never swallowed, and the user still gets a clear message.
    reportError(error, stack);
    if (context.mounted) BmToast.show(context, context.core.errServer, tone: BmTone.error);
    return null;
  }
}

/// Reports an unexpected error to the framework's error handler, which the
/// app forwards to crash reporting. Never includes personal data: only the
/// error object and stack trace.
void reportError(Object error, StackTrace stack) =>
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack, library: 'bricksmela'));

/// Loading, error and data states for one async value. Errors always offer
/// a retry; an offline error keeps a clear message (never a dead end).
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.builder, required this.onRetry, this.loading});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  /// Skeleton matching the final layout; defaults to a centred spinner.
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    final l = context.core;
    // Keep showing data while it refreshes, so content never flickers away.
    if (value.hasValue) return builder(value.requireValue);
    if (value.hasError) {
      final error = value.error!;
      final offline = error is ApiException && error.code == ApiErrorCode.network;
      return BmEmptyState(
        art: offline ? BmEmptyArt.offline : BmEmptyArt.error,
        title: offline ? l.offlineTitle : l.errTitle,
        message: errorMessage(l, error),
        actionLabel: l.actionRetry,
        onAction: onRetry,
      );
    }
    return loading ?? const Center(child: CircularProgressIndicator());
  }
}

/// Owner / Broker / Tenant badge, shown on every listing including the free
/// preview (BR-06).
class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.role, this.solid = false});

  final UserRole role;
  final bool solid;

  @override
  Widget build(BuildContext context) => BmBadge(
    label: context.core.roleLabel(role.name),
    solid: solid,
    icon: switch (role) {
      UserRole.owner => Icons.key_rounded,
      UserRole.broker => Icons.handshake_outlined,
      UserRole.tenant => Icons.person_outline_rounded,
    },
    tone: switch (role) {
      UserRole.owner => BmTone.brand,
      UserRole.broker => BmTone.warning,
      UserRole.tenant => BmTone.info,
    },
  );
}

/// Rating stars with the average and count, or 'No reviews yet'.
class RatingSummary extends StatelessWidget {
  const RatingSummary({super.key, required this.average, required this.count, this.size = 16});

  final double average;
  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l = context.core;
    if (count == 0) return Text(l.noReviewsYet, style: context.text.labelMedium);
    final rating = average.toStringAsFixed(1);
    return RatingStars(
      rating: average,
      size: size,
      trailing: l.ratingSummary(rating, count),
      semanticLabel: l.ratingSemantics(rating, count),
    );
  }
}

/// Status pill for a listing, coloured by what the publisher must do next.
class ListingStatusBadge extends StatelessWidget {
  const ListingStatusBadge({super.key, required this.status});

  final ListingStatus status;

  @override
  Widget build(BuildContext context) => BmBadge(
    label: context.core.listingStatusLabel(status.name),
    tone: switch (status) {
      ListingStatus.live => BmTone.success,
      ListingStatus.pendingReview || ListingStatus.draft => BmTone.info,
      ListingStatus.rejected || ListingStatus.suspended || ListingStatus.deleted => BmTone.error,
      ListingStatus.rented || ListingStatus.full || ListingStatus.pausedByPublisher => BmTone.neutral,
      _ => BmTone.warning,
    },
  );
}

/// Rent line for cards and details, e.g. 'From ₹6,000 / month'.
String rentLine(BuildContext context, ListingPreview p) =>
    BmFormat.rent(context.core, p.rentPaise, isFrom: p.rentIsFrom);
