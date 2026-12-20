import 'package:meta/meta.dart';

import '../models/billing.dart';
import '../models/enums.dart';

/// GST arithmetic in integer paise (BR-18). The server is the authority on
/// every amount; these functions mirror it so the app can explain a price
/// and so the rules have fast unit tests.
abstract final class Gst {
  /// GST on [taxablePaise] at [rateBasisPoints] (1800 = 18%), rounded to
  /// the nearest paisa: 50 + 9 = 59; 100 + 18 = 118.
  static int on(int taxablePaise, int rateBasisPoints) => (taxablePaise * rateBasisPoints / 10000).round();

  /// CGST + SGST for a buyer in the registered state, IGST otherwise.
  /// When the total is odd the extra paisa goes to CGST so parts always
  /// add up to the total.
  static ({int cgst, int sgst, int igst}) split(int gstPaise, {required bool sameState}) {
    if (!sameState) return (cgst: 0, sgst: 0, igst: gstPaise);
    final sgst = gstPaise ~/ 2;
    return (cgst: gstPaise - sgst, sgst: sgst, igst: 0);
  }
}

/// A validated promo code (section 4.4). One code per order; never combined.
@immutable
class PromoOffer {
  const PromoOffer({required this.code, required this.kind, required this.value, this.minPayablePaise = 0});

  final String code;
  final PromoKind kind;

  /// Percent (1..100), paise, or days, depending on [kind].
  final int value;
  final int minPayablePaise;
}

abstract final class Pricing {
  /// Price of [plan] with an optional promo. GST is calculated after the
  /// discount; the struck-through reference price also includes GST.
  static PriceBreakdown quote(Plan plan, {required int gstRateBasisPoints, PromoOffer? promo}) {
    final base = plan.pricePaise;
    var discount = 0;
    var extraDays = 0;
    if (promo != null && base >= promo.minPayablePaise) {
      switch (promo.kind) {
        case PromoKind.percentOff:
          discount = (base * promo.value.clamp(0, 100) / 100).round();
        case PromoKind.flatOff:
          discount = promo.value.clamp(0, base);
        case PromoKind.extraDays:
          extraDays = promo.value;
        case PromoKind.freeTrial:
          discount = base;
      }
    }
    final applied = promo != null && (discount > 0 || extraDays > 0);
    return PriceBreakdown(
      basePaise: base,
      discountPaise: discount,
      gstPaise: Gst.on(base - discount, gstRateBasisPoints),
      gstRateBasisPoints: gstRateBasisPoints,
      shownTotalPaise: plan.shownPaise + Gst.on(plan.shownPaise, gstRateBasisPoints),
      days: plan.days,
      extraDays: extraDays,
      promoCode: applied ? promo.code : null,
    );
  }
}

/// Indian Standard Time (section 4.1). All instants are UTC; IST is a fixed
/// +05:30 offset with no daylight saving. Plan start and end dates are
/// computed by the server and shown as sent.
abstract final class PlanClock {
  static const Duration istOffset = Duration(hours: 5, minutes: 30);

  /// The calendar date in IST for an instant, for 'today' comparisons.
  static DateTime istDate(DateTime instant) {
    final ist = instant.toUtc().add(istOffset);
    return DateTime.utc(ist.year, ist.month, ist.day);
  }
}
