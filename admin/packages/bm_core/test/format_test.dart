import 'package:bm_core/bm_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('money as text', () {
    test('Indian grouping at every length', () {
      const cases = {
        0: '0',
        9: '9',
        999: '999',
        1000: '1,000',
        12500: '12,500',
        99999: '99,999',
        100000: '1,00,000',
        1234567: '12,34,567',
        10000000: '1,00,00,000',
        123456789012: '1,23,45,67,89,012',
        -1: '-1',
        -1000: '-1,000',
        -100000: '-1,00,000',
      };
      cases.forEach((value, text) => expect(BmFormat.indianGroup(value), text, reason: '$value'));
    });

    test('rupees and paise, including amounts below one rupee and negative amounts', () {
      const cases = {
        0: '₹0',
        1: '₹0.01',
        50: '₹0.50',
        100: '₹1',
        105: '₹1.05',
        5900: '₹59',
        1250000: '₹12,500',
        1250050: '₹12,500.50',
        -50: '-₹0.50',
        -100: '-₹1',
        -150: '-₹1.50',
        -1250050: '-₹12,500.50',
      };
      cases.forEach((paise, text) => expect(BmFormat.inr(paise), text, reason: '$paise'));
    });

    test('every amount reads back to the same paise', () {
      for (var paise = -200000; paise <= 200000; paise += 37) {
        final text = BmFormat.inr(paise).replaceAll('₹', '').replaceAll(',', '');
        expect((double.parse(text) * 100).round(), paise, reason: BmFormat.inr(paise));
      }
    });
  });

  group('rupees typed by a user', () {
    test('accepts plain and grouped whole rupees', () {
      expect(BmFormat.parseRupees('12000'), 1200000);
      expect(BmFormat.parseRupees('12,000'), 1200000);
      expect(BmFormat.parseRupees(' ₹ 1,25,000 '), 12500000);
      expect(BmFormat.parseRupees('0'), 0);
    });

    test('blank, negative, decimal and non-numbers are refused', () {
      for (final v in ['', '   ', '-5', '12.5', 'abc', '12k', '1e5', '١٢٣', '₹', ',', '+', '--1', '0x10', '😀']) {
        expect(BmFormat.parseRupees(v), isNull, reason: '"$v"');
      }
    });

    test('what is shown in the box parses back to the same amount', () {
      for (final paise in [0, 100, 50000, 1250000, 999999900]) {
        expect(BmFormat.parseRupees(BmFormat.rupeesInput(paise)), paise);
      }
      expect(BmFormat.rupeesInput(null), '');
    });
  });

  test('dates and times are shown in IST whatever the phone time zone is', () {
    // 18:30 UTC on 31 December is midnight on 1 January in India.
    expect(BmFormat.date(DateTime.utc(2026, 12, 31, 18, 30)), '1 Jan 2027');
    expect(BmFormat.date(DateTime.utc(2026, 12, 31, 18, 29, 59)), '31 Dec 2026');
    expect(BmFormat.time(DateTime.utc(2026, 11, 1, 4, 30)), '10:00 am');
    expect(BmFormat.date(DateTime.utc(2028, 2, 29, 12)), '29 Feb 2028');
  });

  test('file sizes read as B, KB and MB', () {
    expect(BmFormat.fileSize(-5), '0 B');
    expect(BmFormat.fileSize(820), '820 B');
    expect(BmFormat.fileSize(1024), '1 KB');
    expect(BmFormat.fileSize(421888), '412 KB');
    expect(BmFormat.fileSize(1048575), '1024 KB');
    expect(BmFormat.fileSize(1258291), '1.2 MB');
    expect(BmFormat.fileSize(5 * 1024 * 1024), '5.0 MB');
  });
}
