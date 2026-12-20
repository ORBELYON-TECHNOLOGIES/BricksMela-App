/// The typed full name must match the account name, ignoring capital letters
/// and extra spaces; otherwise submission is blocked (section 6.2).
abstract final class NameMatch {
  static String normalise(String name) => name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static bool matches(String typed, String accountName) {
    final a = normalise(typed);
    return a.isNotEmpty && a == normalise(accountName);
  }
}

/// Client-side format checks. They give instant feedback only; the server
/// validates every field again and is never bypassed by these.
abstract final class Validators {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final RegExp _pincode = RegExp(r'^[1-9][0-9]{5}$');
  static final RegExp _mobile = RegExp(r'^[6-9][0-9]{9}$');
  static final RegExp _gstin = RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$');
  static final RegExp _promo = RegExp(r'^[A-Za-z0-9]{4,20}$');

  static const int passwordMin = 8;
  static const int passwordMax = 64;
  static const int otpLength = 6;

  static bool email(String v) => _email.hasMatch(v.trim());

  /// Indian PIN code: six digits, not starting with zero.
  static bool pincode(String v) => _pincode.hasMatch(v.trim());

  /// Indian mobile number: ten digits starting 6 to 9.
  static bool mobile(String v) => _mobile.hasMatch(v.trim());

  static bool gstin(String v) => _gstin.hasMatch(v.trim().toUpperCase());

  /// 4 to 20 letters or digits, not case-sensitive (section 4.4).
  static bool promoCode(String v) => _promo.hasMatch(v.trim());

  static bool passwordLength(String v) => v.length >= passwordMin && v.length <= passwordMax;

  static final RegExp _otp = RegExp('^[0-9]{$otpLength}\$');

  /// Exactly six ASCII digits. Signs, spaces and other number forms that
  /// `int.parse` would accept ('+12345', '0x1234') are not a code.
  static bool otp(String v) => _otp.hasMatch(v);
}

/// Removes phone numbers, emails and links from free text (descriptions,
/// reviews, replies, Tag messages). The server does this authoritatively;
/// the app applies the same rule to the publisher's review preview, so it
/// shows the description as tenants will see it.
abstract final class ContactScrubber {
  // Every repeat is bounded, so the time taken grows in a straight line
  // with the text and a long paste can never freeze the screen.
  static final RegExp _email = RegExp(r'[^\s@]{1,64}@[^\s@]{1,255}\.[^\s@]{2,}');
  static final RegExp _link = RegExp(
    r'(https?:\/\/|www\.)\S+|\b[\w-]{1,63}\.(com|in|net|org|co|io|me)\b\S*',
    caseSensitive: false,
  );
  // Ten or more digits of any script (९८७६..., ৯৮৭৬...), with up to three
  // separators between them: "98765 43210", "98765  43210", "(98) 765-43.210".
  static final RegExp _phone = RegExp(r'(\+?[9९৯][1१১][\s\-.]{0,3})?\(?(?:\p{Nd}[\s\-.()]{0,3}){10,}', unicode: true);
  static final RegExp _spaces = RegExp(r'[ \t]{2,}');

  /// The same rule as the server's: repeated until nothing changes, so
  /// removing one detail can never join what is left into a new one.
  static String scrub(String text) {
    var v = text.replaceAll(_spaces, ' ').trim();
    for (var i = 0; i < 8; i++) {
      final next = v
          .replaceAll(_email, '')
          .replaceAll(_link, '')
          .replaceAll(_phone, '')
          .replaceAll(_spaces, ' ')
          .trim();
      if (next == v) return v;
      v = next;
    }
    return v;
  }
}

/// One step of the on-phone compression ladder.
typedef CompressionStep = ({int longSidePx, int quality});

/// Photo rules (section 5.6, MEDIA-02): WebP of at most 100 KB, compressed
/// on the phone, stepping quality down and then size down to a hard floor.
abstract final class PhotoRules {
  static const int maxBytes = 102400;
  static const int minLongSidePx = 800;
  static const int maxSourceBytes = 15 * 1024 * 1024;
  static const int defaultMaxPhotos = 10;

  /// Quality 80, 72, 65, 60 at 1600 px, then 1440, 1280 and 1080 px at
  /// quality 60. The floor is 1080 px at quality 60.
  static const List<CompressionStep> ladder = [
    (longSidePx: 1600, quality: 80),
    (longSidePx: 1600, quality: 72),
    (longSidePx: 1600, quality: 65),
    (longSidePx: 1600, quality: 60),
    (longSidePx: 1440, quality: 60),
    (longSidePx: 1280, quality: 60),
    (longSidePx: 1080, quality: 60),
  ];

  /// Runs the ladder with [encode] and returns the first result that fits
  /// in 100 KB, or null when even the floor does not fit (the photo is then
  /// not uploaded and the user chooses another or retakes it).
  static Future<List<int>?> compress(Future<List<int>> Function(CompressionStep step) encode) async {
    for (final step in ladder) {
      final bytes = await encode(step);
      if (bytes.isNotEmpty && bytes.length <= maxBytes) return bytes;
    }
    return null;
  }
}
