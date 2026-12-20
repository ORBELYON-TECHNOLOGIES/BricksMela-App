import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'plans_l10n_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of PlansL10n
/// returned by `PlansL10n.of(context)`.
///
/// Applications need to include `PlansL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/plans_l10n.dart';
///
/// return MaterialApp(
///   localizationsDelegates: PlansL10n.localizationsDelegates,
///   supportedLocales: PlansL10n.supportedLocales,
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
/// be consistent with the languages listed in the PlansL10n.supportedLocales
/// property.
abstract class PlansL10n {
  PlansL10n(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static PlansL10n of(BuildContext context) {
    return Localizations.of<PlansL10n>(context, PlansL10n)!;
  }

  static const LocalizationsDelegate<PlansL10n> delegate = _PlansL10nDelegate();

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

  /// No description provided for @tenantTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock every home'**
  String get tenantTitle;

  /// No description provided for @tenantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One plan opens every listing on BricksMela until it ends.'**
  String get tenantSubtitle;

  /// No description provided for @publisherTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your listings live'**
  String get publisherTitle;

  /// No description provided for @publisherSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One plan covers unlimited properties. Its days start when your first listing goes live.'**
  String get publisherSubtitle;

  /// No description provided for @planDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String planDays(Object count);

  /// No description provided for @planTotal.
  ///
  /// In en, this message translates to:
  /// **'{total} for {days} days, incl. GST'**
  String planTotal(Object total, Object days);

  /// No description provided for @planBreakdown.
  ///
  /// In en, this message translates to:
  /// **'{price} + {gst} GST'**
  String planBreakdown(Object price, Object gst);

  /// No description provided for @referencePrice.
  ///
  /// In en, this message translates to:
  /// **'Reference price {price}'**
  String referencePrice(Object price);

  /// No description provided for @includes.
  ///
  /// In en, this message translates to:
  /// **'What you get'**
  String get includes;

  /// No description provided for @tenantUnlock1.
  ///
  /// In en, this message translates to:
  /// **'All photos and full details of every listing'**
  String get tenantUnlock1;

  /// No description provided for @tenantUnlock2.
  ///
  /// In en, this message translates to:
  /// **'Locality, PIN code and the full address where the publisher shows it'**
  String get tenantUnlock2;

  /// No description provided for @tenantUnlock3.
  ///
  /// In en, this message translates to:
  /// **'The owner or broker\'s verified phone and WhatsApp'**
  String get tenantUnlock3;

  /// No description provided for @tenantUnlock4.
  ///
  /// In en, this message translates to:
  /// **'Reviews, compare and Tag'**
  String get tenantUnlock4;

  /// No description provided for @fairUse.
  ///
  /// In en, this message translates to:
  /// **'Fair use per day: {numbers} number views, {tags} Tags and {views} listing views. Limits reset at midnight IST.'**
  String fairUse(Object numbers, Object tags, Object views);

  /// No description provided for @publisherUnlock1.
  ///
  /// In en, this message translates to:
  /// **'Unlimited properties under one plan'**
  String get publisherUnlock1;

  /// No description provided for @publisherUnlock2.
  ///
  /// In en, this message translates to:
  /// **'Leads, analytics, reviews and replies'**
  String get publisherUnlock2;

  /// No description provided for @publisherUnlock3.
  ///
  /// In en, this message translates to:
  /// **'Days are counted only from your first live listing'**
  String get publisherUnlock3;

  /// No description provided for @payOnce.
  ///
  /// In en, this message translates to:
  /// **'Pay once'**
  String get payOnce;

  /// No description provided for @autoRenew.
  ///
  /// In en, this message translates to:
  /// **'Auto-renew'**
  String get autoRenew;

  /// No description provided for @payOnceTenantNote.
  ///
  /// In en, this message translates to:
  /// **'The plan ends at 11:59:59 pm IST on its last day. Nothing is charged again.'**
  String get payOnceTenantNote;

  /// No description provided for @autoRenewNote.
  ///
  /// In en, this message translates to:
  /// **'Renews automatically at the price you agree to today. Turn it off any time from Subscription; the current period then continues to its end.'**
  String get autoRenewNote;

  /// No description provided for @payOncePublisherNote.
  ///
  /// In en, this message translates to:
  /// **'When a one-time plan ends, your listings and photos are deleted. Listing again starts fresh.'**
  String get payOncePublisherNote;

  /// No description provided for @autoRenewPublisherNote.
  ///
  /// In en, this message translates to:
  /// **'If a renewal fails after 3 days of retries or is turned off, listings are paused for {days} days and then deleted.'**
  String autoRenewPublisherNote(Object days);

  /// No description provided for @payWith.
  ///
  /// In en, this message translates to:
  /// **'Pay with'**
  String get payWith;

  /// No description provided for @googlePlay.
  ///
  /// In en, this message translates to:
  /// **'Google Play'**
  String get googlePlay;

  /// No description provided for @payOnline.
  ///
  /// In en, this message translates to:
  /// **'UPI, cards, net banking, wallets'**
  String get payOnline;

  /// No description provided for @payOnlineCaption.
  ///
  /// In en, this message translates to:
  /// **'Secure online payment'**
  String get payOnlineCaption;

  /// No description provided for @googlePlayCaption.
  ///
  /// In en, this message translates to:
  /// **'Billed by Google'**
  String get googlePlayCaption;

  /// No description provided for @promoCode.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get promoCode;

  /// No description provided for @promoHint.
  ///
  /// In en, this message translates to:
  /// **'4 to 20 letters or digits'**
  String get promoHint;

  /// No description provided for @promoOnlineOnly.
  ///
  /// In en, this message translates to:
  /// **'Promo codes apply to online payments only. Google Play uses its own offers.'**
  String get promoOnlineOnly;

  /// No description provided for @promoApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get promoApply;

  /// No description provided for @promoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get promoRemove;

  /// No description provided for @promoApplied.
  ///
  /// In en, this message translates to:
  /// **'{code} applied'**
  String promoApplied(Object code);

  /// No description provided for @promoFormat.
  ///
  /// In en, this message translates to:
  /// **'Enter 4 to 20 letters or digits.'**
  String get promoFormat;

  /// No description provided for @billingPincode.
  ///
  /// In en, this message translates to:
  /// **'Billing PIN code'**
  String get billingPincode;

  /// No description provided for @billingPincodeHelper.
  ///
  /// In en, this message translates to:
  /// **'Used for the place of supply on your GST invoice.'**
  String get billingPincodeHelper;

  /// No description provided for @pincodeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 6-digit PIN code.'**
  String get pincodeError;

  /// No description provided for @gstin.
  ///
  /// In en, this message translates to:
  /// **'GSTIN for a business invoice'**
  String get gstin;

  /// No description provided for @gstinError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 15-character GSTIN.'**
  String get gstinError;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Price summary'**
  String get summary;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @gst.
  ///
  /// In en, this message translates to:
  /// **'GST ({rate}%)'**
  String gst(Object rate);

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total to pay'**
  String get total;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @durationExtra.
  ///
  /// In en, this message translates to:
  /// **'{days} days + {extra} free'**
  String durationExtra(Object days, Object extra);

  /// No description provided for @noRefundTenant.
  ///
  /// In en, this message translates to:
  /// **'Tenant plans are not refunded after they start.'**
  String get noRefundTenant;

  /// No description provided for @noRefundPublisher.
  ///
  /// In en, this message translates to:
  /// **'A publisher plan is refunded in full only if every listing submitted under it is rejected and none goes live.'**
  String get noRefundPublisher;

  /// No description provided for @pay.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String pay(Object amount);

  /// No description provided for @startFree.
  ///
  /// In en, this message translates to:
  /// **'Start free trial'**
  String get startFree;

  /// No description provided for @processingTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment processing'**
  String get processingTitle;

  /// No description provided for @processingBody.
  ///
  /// In en, this message translates to:
  /// **'We are confirming your payment with the provider. This can take up to 2 minutes. Please do not pay again.'**
  String get processingBody;

  /// No description provided for @processingSlow.
  ///
  /// In en, this message translates to:
  /// **'This is taking longer than usual. Your plan will start automatically once the payment is confirmed, and you will be notified. If money was taken and the plan does not start, it will be refunded.'**
  String get processingSlow;

  /// No description provided for @paymentNotCompletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment not completed'**
  String get paymentNotCompletedTitle;

  /// No description provided for @paymentCancelled.
  ///
  /// In en, this message translates to:
  /// **'Payment cancelled. You have not been charged.'**
  String get paymentCancelled;

  /// No description provided for @paymentFailed.
  ///
  /// In en, this message translates to:
  /// **'The payment did not go through. You have not been charged.'**
  String get paymentFailed;

  /// No description provided for @paymentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This payment method is not available on this device.'**
  String get paymentUnavailable;

  /// No description provided for @paymentRefundPending.
  ///
  /// In en, this message translates to:
  /// **'This payment could not be applied and is being refunded to your original payment method.'**
  String get paymentRefundPending;

  /// No description provided for @paymentUnderReview.
  ///
  /// In en, this message translates to:
  /// **'We are reviewing this payment. You will be notified shortly.'**
  String get paymentUnderReview;

  /// No description provided for @unlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything is unlocked'**
  String get unlockedTitle;

  /// No description provided for @unlockedBody.
  ///
  /// In en, this message translates to:
  /// **'Every listing is now open to you until {date}.'**
  String unlockedBody(Object date);

  /// No description provided for @waitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Your plan is ready'**
  String get waitingTitle;

  /// No description provided for @waitingBody.
  ///
  /// In en, this message translates to:
  /// **'It is waiting for your first live listing. No days are used until then.'**
  String get waitingBody;

  /// No description provided for @activeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your plan is active'**
  String get activeTitle;

  /// No description provided for @activeBody.
  ///
  /// In en, this message translates to:
  /// **'Your listings stay live until {date}.'**
  String activeBody(Object date);

  /// No description provided for @subscriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscriptionTitle;

  /// No description provided for @noPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'No active plan'**
  String get noPlanTitle;

  /// No description provided for @noPlanTenant.
  ///
  /// In en, this message translates to:
  /// **'Choose a plan to unlock every listing.'**
  String get noPlanTenant;

  /// No description provided for @noPlanPublisher.
  ///
  /// In en, this message translates to:
  /// **'Choose a plan to submit and keep your listings live.'**
  String get noPlanPublisher;

  /// No description provided for @choosePlan.
  ///
  /// In en, this message translates to:
  /// **'Choose a plan'**
  String get choosePlan;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your first live listing'**
  String get statusWaiting;

  /// No description provided for @statusEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get statusEnded;

  /// No description provided for @daysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left} other{{count} days left}}'**
  String daysLeft(int count);

  /// No description provided for @endsOn.
  ///
  /// In en, this message translates to:
  /// **'Ends on'**
  String get endsOn;

  /// No description provided for @startedOn.
  ///
  /// In en, this message translates to:
  /// **'Started on'**
  String get startedOn;

  /// No description provided for @nextRenewal.
  ///
  /// In en, this message translates to:
  /// **'Next renewal'**
  String get nextRenewal;

  /// No description provided for @renewalPrice.
  ///
  /// In en, this message translates to:
  /// **'Renewal price'**
  String get renewalPrice;

  /// No description provided for @plusGst.
  ///
  /// In en, this message translates to:
  /// **'{amount} + GST'**
  String plusGst(Object amount);

  /// No description provided for @turnOffAutoRenew.
  ///
  /// In en, this message translates to:
  /// **'Turn off auto-renew'**
  String get turnOffAutoRenew;

  /// No description provided for @turnOnAutoRenew.
  ///
  /// In en, this message translates to:
  /// **'Turn on auto-renew'**
  String get turnOnAutoRenew;

  /// No description provided for @turnOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off auto-renew?'**
  String get turnOffTitle;

  /// No description provided for @turnOffBody.
  ///
  /// In en, this message translates to:
  /// **'The next charge is stopped. Your current period continues until {date}.'**
  String turnOffBody(Object date);

  /// No description provided for @autoRenewOff.
  ///
  /// In en, this message translates to:
  /// **'Auto-renew is off. Your plan ends on {date}.'**
  String autoRenewOff(Object date);

  /// No description provided for @autoRenewOn.
  ///
  /// In en, this message translates to:
  /// **'Auto-renew is on.'**
  String get autoRenewOn;

  /// No description provided for @buyMore.
  ///
  /// In en, this message translates to:
  /// **'Add more days'**
  String get buyMore;

  /// No description provided for @invoicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoicesTitle;

  /// No description provided for @invoicesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No invoices yet'**
  String get invoicesEmptyTitle;

  /// No description provided for @invoicesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'GST invoices for your online payments appear here and are emailed to you.'**
  String get invoicesEmptyBody;

  /// No description provided for @creditNote.
  ///
  /// In en, this message translates to:
  /// **'Credit note'**
  String get creditNote;

  /// No description provided for @taxInvoice.
  ///
  /// In en, this message translates to:
  /// **'Tax invoice'**
  String get taxInvoice;

  /// No description provided for @invoiceOpenPdf.
  ///
  /// In en, this message translates to:
  /// **'Open PDF'**
  String get invoiceOpenPdf;

  /// No description provided for @invoiceOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'This invoice could not be opened. Please try again.'**
  String get invoiceOpenFailed;

  /// No description provided for @taxable.
  ///
  /// In en, this message translates to:
  /// **'Taxable value'**
  String get taxable;

  /// No description provided for @cgst.
  ///
  /// In en, this message translates to:
  /// **'CGST'**
  String get cgst;

  /// No description provided for @sgst.
  ///
  /// In en, this message translates to:
  /// **'SGST'**
  String get sgst;

  /// No description provided for @igst.
  ///
  /// In en, this message translates to:
  /// **'IGST'**
  String get igst;

  /// No description provided for @placeOfSupply.
  ///
  /// In en, this message translates to:
  /// **'Place of supply'**
  String get placeOfSupply;

  /// No description provided for @sac.
  ///
  /// In en, this message translates to:
  /// **'SAC code'**
  String get sac;

  /// No description provided for @buyerGstin.
  ///
  /// In en, this message translates to:
  /// **'Buyer GSTIN'**
  String get buyerGstin;

  /// No description provided for @planName.
  ///
  /// In en, this message translates to:
  /// **'{code, select, publisher_7{Publisher plan - 7 days} publisher_30{Publisher plan - 30 days} tenant_7{Tenant plan - 7 days} tenant_30{Tenant plan - 30 days} other{BricksMela plan}}'**
  String planName(String code);
}

class _PlansL10nDelegate extends LocalizationsDelegate<PlansL10n> {
  const _PlansL10nDelegate();

  @override
  Future<PlansL10n> load(Locale locale) {
    return SynchronousFuture<PlansL10n>(lookupPlansL10n(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_PlansL10nDelegate old) => false;
}

PlansL10n lookupPlansL10n(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return PlansL10nEn();
  }

  throw FlutterError(
    'PlansL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
