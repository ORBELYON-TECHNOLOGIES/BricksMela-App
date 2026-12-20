// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'plans_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class PlansL10nEn extends PlansL10n {
  PlansL10nEn([String locale = 'en']) : super(locale);

  @override
  String get tenantTitle => 'Unlock every home';

  @override
  String get tenantSubtitle => 'One plan opens every listing on BricksMela until it ends.';

  @override
  String get publisherTitle => 'Keep your listings live';

  @override
  String get publisherSubtitle =>
      'One plan covers unlimited properties. Its days start when your first listing goes live.';

  @override
  String planDays(Object count) {
    return '$count days';
  }

  @override
  String planTotal(Object total, Object days) {
    return '$total for $days days, incl. GST';
  }

  @override
  String planBreakdown(Object price, Object gst) {
    return '$price + $gst GST';
  }

  @override
  String referencePrice(Object price) {
    return 'Reference price $price';
  }

  @override
  String get includes => 'What you get';

  @override
  String get tenantUnlock1 => 'All photos and full details of every listing';

  @override
  String get tenantUnlock2 => 'Locality, PIN code and the full address where the publisher shows it';

  @override
  String get tenantUnlock3 => 'The owner or broker\'s verified phone and WhatsApp';

  @override
  String get tenantUnlock4 => 'Reviews, compare and Tag';

  @override
  String fairUse(Object numbers, Object tags, Object views) {
    return 'Fair use per day: $numbers number views, $tags Tags and $views listing views. Limits reset at midnight IST.';
  }

  @override
  String get publisherUnlock1 => 'Unlimited properties under one plan';

  @override
  String get publisherUnlock2 => 'Leads, analytics, reviews and replies';

  @override
  String get publisherUnlock3 => 'Days are counted only from your first live listing';

  @override
  String get payOnce => 'Pay once';

  @override
  String get autoRenew => 'Auto-renew';

  @override
  String get payOnceTenantNote => 'The plan ends at 11:59:59 pm IST on its last day. Nothing is charged again.';

  @override
  String get autoRenewNote =>
      'Renews automatically at the price you agree to today. Turn it off any time from Subscription; the current period then continues to its end.';

  @override
  String get payOncePublisherNote =>
      'When a one-time plan ends, your listings and photos are deleted. Listing again starts fresh.';

  @override
  String autoRenewPublisherNote(Object days) {
    return 'If a renewal fails after 3 days of retries or is turned off, listings are paused for $days days and then deleted.';
  }

  @override
  String get payWith => 'Pay with';

  @override
  String get googlePlay => 'Google Play';

  @override
  String get payOnline => 'UPI, cards, net banking, wallets';

  @override
  String get payOnlineCaption => 'Secure online payment';

  @override
  String get googlePlayCaption => 'Billed by Google';

  @override
  String get promoCode => 'Promo code';

  @override
  String get promoHint => '4 to 20 letters or digits';

  @override
  String get promoOnlineOnly => 'Promo codes apply to online payments only. Google Play uses its own offers.';

  @override
  String get promoApply => 'Apply';

  @override
  String get promoRemove => 'Remove';

  @override
  String promoApplied(Object code) {
    return '$code applied';
  }

  @override
  String get promoFormat => 'Enter 4 to 20 letters or digits.';

  @override
  String get billingPincode => 'Billing PIN code';

  @override
  String get billingPincodeHelper => 'Used for the place of supply on your GST invoice.';

  @override
  String get pincodeError => 'Enter a valid 6-digit PIN code.';

  @override
  String get gstin => 'GSTIN for a business invoice';

  @override
  String get gstinError => 'Enter a valid 15-character GSTIN.';

  @override
  String get summary => 'Price summary';

  @override
  String get price => 'Price';

  @override
  String get discount => 'Discount';

  @override
  String gst(Object rate) {
    return 'GST ($rate%)';
  }

  @override
  String get total => 'Total to pay';

  @override
  String get duration => 'Duration';

  @override
  String durationExtra(Object days, Object extra) {
    return '$days days + $extra free';
  }

  @override
  String get noRefundTenant => 'Tenant plans are not refunded after they start.';

  @override
  String get noRefundPublisher =>
      'A publisher plan is refunded in full only if every listing submitted under it is rejected and none goes live.';

  @override
  String pay(Object amount) {
    return 'Pay $amount';
  }

  @override
  String get startFree => 'Start free trial';

  @override
  String get processingTitle => 'Payment processing';

  @override
  String get processingBody =>
      'We are confirming your payment with the provider. This can take up to 2 minutes. Please do not pay again.';

  @override
  String get processingSlow =>
      'This is taking longer than usual. Your plan will start automatically once the payment is confirmed, and you will be notified. If money was taken and the plan does not start, it will be refunded.';

  @override
  String get paymentNotCompletedTitle => 'Payment not completed';

  @override
  String get paymentCancelled => 'Payment cancelled. You have not been charged.';

  @override
  String get paymentFailed => 'The payment did not go through. You have not been charged.';

  @override
  String get paymentUnavailable => 'This payment method is not available on this device.';

  @override
  String get paymentRefundPending =>
      'This payment could not be applied and is being refunded to your original payment method.';

  @override
  String get paymentUnderReview => 'We are reviewing this payment. You will be notified shortly.';

  @override
  String get unlockedTitle => 'Everything is unlocked';

  @override
  String unlockedBody(Object date) {
    return 'Every listing is now open to you until $date.';
  }

  @override
  String get waitingTitle => 'Your plan is ready';

  @override
  String get waitingBody => 'It is waiting for your first live listing. No days are used until then.';

  @override
  String get activeTitle => 'Your plan is active';

  @override
  String activeBody(Object date) {
    return 'Your listings stay live until $date.';
  }

  @override
  String get subscriptionTitle => 'Subscription';

  @override
  String get noPlanTitle => 'No active plan';

  @override
  String get noPlanTenant => 'Choose a plan to unlock every listing.';

  @override
  String get noPlanPublisher => 'Choose a plan to submit and keep your listings live.';

  @override
  String get choosePlan => 'Choose a plan';

  @override
  String get statusActive => 'Active';

  @override
  String get statusWaiting => 'Waiting for your first live listing';

  @override
  String get statusEnded => 'Ended';

  @override
  String daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days left', one: '1 day left');
    return '$_temp0';
  }

  @override
  String get endsOn => 'Ends on';

  @override
  String get startedOn => 'Started on';

  @override
  String get nextRenewal => 'Next renewal';

  @override
  String get renewalPrice => 'Renewal price';

  @override
  String plusGst(Object amount) {
    return '$amount + GST';
  }

  @override
  String get turnOffAutoRenew => 'Turn off auto-renew';

  @override
  String get turnOnAutoRenew => 'Turn on auto-renew';

  @override
  String get turnOffTitle => 'Turn off auto-renew?';

  @override
  String turnOffBody(Object date) {
    return 'The next charge is stopped. Your current period continues until $date.';
  }

  @override
  String autoRenewOff(Object date) {
    return 'Auto-renew is off. Your plan ends on $date.';
  }

  @override
  String get autoRenewOn => 'Auto-renew is on.';

  @override
  String get buyMore => 'Add more days';

  @override
  String get invoicesTitle => 'Invoices';

  @override
  String get invoicesEmptyTitle => 'No invoices yet';

  @override
  String get invoicesEmptyBody => 'GST invoices for your online payments appear here and are emailed to you.';

  @override
  String get creditNote => 'Credit note';

  @override
  String get taxInvoice => 'Tax invoice';

  @override
  String get invoiceOpenPdf => 'Open PDF';

  @override
  String get invoiceOpenFailed => 'This invoice could not be opened. Please try again.';

  @override
  String get taxable => 'Taxable value';

  @override
  String get cgst => 'CGST';

  @override
  String get sgst => 'SGST';

  @override
  String get igst => 'IGST';

  @override
  String get placeOfSupply => 'Place of supply';

  @override
  String get sac => 'SAC code';

  @override
  String get buyerGstin => 'Buyer GSTIN';

  @override
  String planName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'publisher_7': 'Publisher plan - 7 days',
      'publisher_30': 'Publisher plan - 30 days',
      'tenant_7': 'Tenant plan - 7 days',
      'tenant_30': 'Tenant plan - 30 days',
      'other': 'BricksMela plan',
    });
    return '$_temp0';
  }
}
