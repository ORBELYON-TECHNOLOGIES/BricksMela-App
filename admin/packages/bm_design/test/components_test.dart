// Behaviour of the shared components that every screen relies on: label
// fitting, content width, long values, field counters, the top bar hairline,
// keyboard focus and the type scale.
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {double textScale = 1, Brightness brightness = Brightness.light}) => MaterialApp(
  theme: brightness == Brightness.light ? BmTheme.light() : BmTheme.dark(),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child,
    ),
  ),
);

/// Height of the laid-out label inside the only [BmButton] on screen.
double _labelHeight(WidgetTester tester) =>
    tester.getSize(find.descendant(of: find.byType(BmButton), matching: find.byType(Text))).height;

void main() {
  group('type scale', () {
    test('every style states its own letter spacing, so Material defaults cannot leak in', () {
      const styles = {
        'display34': BmType.display34,
        'display28': BmType.display28,
        'display24': BmType.display24,
        'price22': BmType.price22,
        'price18': BmType.price18,
        'headline20': BmType.headline20,
        'headline17': BmType.headline17,
        'body15': BmType.body15,
        'body14': BmType.body14,
        'label13': BmType.label13,
        'label12': BmType.label12,
      };
      for (final MapEntry(key: name, value: style) in styles.entries) {
        expect(style.letterSpacing, isNotNull, reason: name);
        expect(style.height, isNotNull, reason: name);
      }
      // Labels carry the +2% of SRS 26.3; body text sits at Inter's own spacing.
      expect(BmType.label13.letterSpacing, closeTo(13 * 0.02, 0.001));
      expect(BmType.label12.letterSpacing, closeTo(12 * 0.02, 0.001));
      expect(BmType.body15.letterSpacing, 0);
      expect(BmType.body14.letterSpacing, 0);
    });

    testWidgets('the theme a screen reads keeps those values', (tester) async {
      late TextTheme text;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) {
              text = context.text;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(text.bodyLarge!.letterSpacing, 0);
      expect(text.bodyMedium!.letterSpacing, 0);
      expect(text.titleMedium!.letterSpacing, BmType.headline17.letterSpacing);
      expect(text.titleLarge!.letterSpacing, BmType.headline20.letterSpacing);
      expect(text.headlineLarge!.fontFamily, BmType.inter);
    });
  });

  group('BmButton label', () {
    Future<void> pump(WidgetTester tester, double width, String label, {double textScale = 1}) => tester.pumpWidget(
      _host(
        Center(
          child: SizedBox(
            width: width,
            child: BmButton(label: label, onPressed: () {}),
          ),
        ),
        textScale: textScale,
      ),
    );

    testWidgets('fits on one line when there is room', (tester) async {
      await pump(tester, 400, 'Show number');
      final oneLine = _labelHeight(tester);
      expect(tester.getSize(find.byType(BmButton)).height, 52);
      // 24 characters of the 17 px test font need 408 px and have 376: the
      // label is drawn smaller on one line and the button keeps its height.
      await pump(tester, 400, 'Continue to the payments');
      expect(_labelHeight(tester), lessThanOrEqualTo(oneLine));
      expect(tester.getSize(find.byType(BmButton)).height, 52);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a label that is slightly too wide shrinks instead of wrapping', (tester) async {
      await pump(tester, 400, 'Continue to payment');
      final natural = tester.getSize(find.text('Continue to payment'));
      // 10% narrower than the label needs, plus the button's own padding.
      await pump(tester, natural.width * 0.9 + 24, 'Continue to payment');
      expect(tester.getSize(find.byType(BmButton)).height, 52, reason: 'still one line');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a much longer label wraps to two lines at full size', (tester) async {
      await pump(tester, 400, 'Continue to payment');
      final oneLine = tester.getSize(find.text('Continue to payment')).height;
      await pump(tester, 120, 'Continue to payment');
      expect(tester.getSize(find.text('Continue to payment')).height, greaterThan(oneLine * 1.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('holds at 200% text in a 320 dp window, inside a dialog too', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => Center(
              child: BmButton(
                label: 'Open',
                onPressed: () => BmSheet.confirm(
                  context,
                  title: 'Delete this listing?',
                  message: 'This cannot be undone.',
                  confirmLabel: 'Delete listing',
                  cancelLabel: 'Keep listing',
                  destructive: true,
                ),
              ),
            ),
          ),
          textScale: 2,
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Delete listing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('announces itself as one button and ignores taps while loading', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          Center(
            child: BmButton(label: 'Pay', loading: true, onPressed: () => taps++),
          ),
        ),
      );
      await tester.tap(find.byType(BmButton), warnIfMissed: false);
      expect(taps, 0);
      expect(find.bySemanticsLabel('Pay'), findsOneWidget);
    });
  });

  group('BmContent', () {
    testWidgets('gives a short child the whole column, capped on wide windows', (tester) async {
      tester.view.physicalSize = const Size(1366, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          const Scaffold(
            body: Column(
              children: [
                BmContent(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text('Title', key: Key('t'))],
                  ),
                ),
                BmContent(
                  child: BmCard(key: Key('card'), child: Text('Short')),
                ),
              ],
            ),
          ),
        ),
      );
      final card = tester.getRect(find.byKey(const Key('card')));
      expect(card.width, BmBreakpoints.contentMax - 2 * BmSpace.page);
      // The title starts on the same edge as the card under it.
      expect(tester.getTopLeft(find.byKey(const Key('t'))).dx, card.left);
    });

    testWidgets('fills a phone', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          const Scaffold(
            body: BmContent(child: BmCard(child: Text('Short'))),
          ),
        ),
      );
      expect(tester.getSize(find.byType(BmCard)).width, 360 - 2 * BmSpace.page);
    });
  });

  testWidgets('KeyValueRow puts a long value under its label, read from the start edge', (tester) async {
    await tester.pumpWidget(
      _host(
        const Scaffold(
          body: Column(
            children: [
              KeyValueRow(label: 'Rent', value: '₹8,900'),
              KeyValueRow(label: 'Message', value: 'Is the flat available from next week? I can visit on Saturday.'),
            ],
          ),
        ),
      ),
    );
    expect(tester.getTopLeft(find.text('₹8,900')).dx, greaterThan(tester.getTopLeft(find.text('Rent')).dx));
    final label = tester.getRect(find.text('Message'));
    final value = tester.getRect(find.textContaining('Is the flat'));
    expect(value.left, label.left);
    expect(value.top, greaterThanOrEqualTo(label.bottom));
  });

  testWidgets('a one-line field shows its character count only near the limit', (tester) async {
    await tester.pumpWidget(
      _host(
        const Scaffold(
          body: Column(
            children: [
              BmTextField(label: 'Name', maxLength: 10),
              BmTextField(label: 'About', maxLength: 500, maxLines: 4),
            ],
          ),
        ),
      ),
    );
    expect(find.text('0/10'), findsNothing);
    expect(find.text('0/500'), findsOneWidget, reason: 'long answers always show their limit');
    await tester.enterText(find.byType(TextFormField).first, '12345678');
    await tester.pump();
    expect(find.text('8/10'), findsOneWidget);
  });

  testWidgets('the top bar draws a hairline only while content is scrolled under it', (tester) async {
    await tester.pumpWidget(
      _host(
        BmPage(
          title: 'Invoices',
          body: ListView(children: [for (var i = 0; i < 40; i++) SizedBox(height: 60, child: Text('Row $i'))]),
        ),
      ),
    );
    double hairline() => tester
        .widget<AnimatedOpacity>(find.descendant(of: find.byType(AppBar), matching: find.byType(AnimatedOpacity)))
        .opacity;
    expect(hairline(), 0);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(hairline(), 1);
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(hairline(), 0);
  });

  testWidgets('scrolling a page rebuilds neither the page nor its body', (tester) async {
    var pageBuilds = 0;
    var bodyBuilds = 0;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) {
            pageBuilds++;
            return BmPage(
              title: 'Invoices',
              body: Builder(
                builder: (context) {
                  bodyBuilds++;
                  return ListView(children: [for (var i = 0; i < 40; i++) SizedBox(height: 60, child: Text('Row $i'))]);
                },
              ),
            );
          },
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect((pageBuilds, bodyBuilds), (1, 1), reason: 'only the hairline under the top bar listens to scrolling');
  });

  testWidgets('keyboard focus draws a ring; touch does not', (tester) async {
    await tester.pumpWidget(
      _host(
        Center(
          child: BmButton(label: 'Save', expand: false, onPressed: () {}),
        ),
      ),
    );
    Finder ring() => find.descendant(
      of: find.byType(Pressable),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && '${w.foregroundPainter.runtimeType}' == '_FocusRingPainter',
      ),
    );
    expect(ring(), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.highlightMode, FocusHighlightMode.traditional);
    expect(ring(), findsOneWidget);
  });

  testWidgets('a screen reader can press every control, and each is at least 48 dp to touch', (tester) async {
    final handle = tester.ensureSemantics();
    final pressed = <String>[];
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BmButton(label: 'Pay', onPressed: () => pressed.add('Pay')),
              BmButton(label: 'Edit', size: BmButtonSize.small, expand: false, onPressed: () => pressed.add('Edit')),
              BmChip(label: 'PG', onTap: () => pressed.add('PG')),
              BmLink(label: 'Skip', onTap: () => pressed.add('Skip')),
              BmSegmented<int>(options: const {1: 'Light', 2: 'Dark'}, value: 1, onChanged: (_) => pressed.add('Dark')),
              BmStatTile(label: 'Leads', value: '2', icon: Icons.groups, onTap: () => pressed.add('Leads')),
            ],
          ),
        ),
      ),
    );
    for (final label in ['Pay', 'Edit', 'PG', 'Skip', 'Dark', 'Leads: 2']) {
      final node = find.semantics.byLabel(label);
      expect(node, findsOne, reason: label);
      final size = tester.getSemantics(find.bySemanticsLabel(label)).rect.size;
      expect(size.width, greaterThanOrEqualTo(kBmMinTouch), reason: '$label width');
      expect(size.height, greaterThanOrEqualTo(kBmMinTouch), reason: '$label height');
      tester.semantics.tap(node);
      await tester.pump();
    }
    expect(pressed, ['Pay', 'Edit', 'PG', 'Skip', 'Dark', 'Leads']);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('a small button and a chip are still drawn 40 dp high', (tester) async {
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: Column(
            children: [
              BmButton(label: 'Edit', size: BmButtonSize.small, expand: false, onPressed: () {}),
              const BmChip(label: 'Flat / Apartment'),
            ],
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(BmButton)).height, kBmMinTouch);
    expect(tester.getSize(find.descendant(of: find.byType(BmButton), matching: find.byType(Pressable))).height, 40);
    expect(tester.getSize(find.byType(BmChip)).height, kBmMinTouch);
    expect(tester.getSize(find.byType(AnimatedContainer)).height, 40);
  });

  testWidgets('rows of chips and rows of badges are both 8 dp apart', (tester) async {
    double gap(Finder items) {
      final rects = [for (final e in items.evaluate()) tester.getRect(find.byWidget(e.widget))];
      final first = rects.first;
      final below = rects.firstWhere((r) => r.top > first.top);
      return below.top - first.bottom;
    }

    await tester.pumpWidget(
      _host(
        const Scaffold(
          body: SizedBox(
            width: 200,
            child: BmChipWrap(
              children: [
                BmBadge(label: 'Recently confirmed'),
                BmBadge(label: 'Saved by 13 people'),
              ],
            ),
          ),
        ),
      ),
    );
    expect(gap(find.byType(BmBadge)), BmSpace.x2);

    await tester.pumpWidget(
      _host(
        const Scaffold(
          body: SizedBox(
            width: 200,
            child: BmChipWrap(
              children: [
                BmChip(label: 'Flat / Apartment'),
                BmChip(label: 'Room / Roommate'),
              ],
            ),
          ),
        ),
      ),
    );
    // Drawn chip to drawn chip: the touch room of the two rows makes the gap.
    expect(gap(find.byType(AnimatedContainer)), BmSpace.x2);
  });

  testWidgets('a selected chip and a solid brand badge use the measured brand fill in dark', (tester) async {
    await tester.pumpWidget(
      _host(
        const Scaffold(
          body: Column(
            children: [
              BmChip(label: '30 days', selected: true),
              BmBadge(label: 'Owner', solid: true),
            ],
          ),
        ),
        brightness: Brightness.dark,
      ),
    );
    final chip = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
    expect((chip.decoration! as ShapeDecoration).color, BmColors.dark.brandFill);
    final badge = tester.widget<DecoratedBox>(
      find.descendant(of: find.byType(BmBadge), matching: find.byType(DecoratedBox)),
    );
    expect((badge.decoration as ShapeDecoration).color, BmColors.dark.brandFill);
    expect(tester.widget<Text>(find.text('Owner')).style!.color, BmColors.dark.onBrand);
  });

  testWidgets('a skeleton block with no width fills the width it is given', (tester) async {
    await tester.pumpWidget(
      _host(
        const Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [BmSkeleton(height: 120), BmSkeleton(width: 72, height: 22)],
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(BmSkeleton).first), const Size(300, 120));
    expect(tester.getSize(find.byType(BmSkeleton).last), const Size(72, 22));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
