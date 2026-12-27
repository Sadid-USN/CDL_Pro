import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child, {bool reduced = false, bool dark = false}) =>
      MaterialApp(
        theme: ThemeData(
          extensions: [dark ? StudyTheme.dark : StudyTheme.light],
        ),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Center(child: child),
        ),
      );

  testWidgets('loader runs only while needed and respects reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(host(const CdlProLoader(), dark: true));
    await tester.pump(const Duration(milliseconds: 240));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(host(const CdlProLoader(), reduced: true));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(host(const CdlProLoader.compact(size: 18)));
    await tester.pump();
    expect(tester.getSize(find.byType(CdlProLoader)), const Size.square(18));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets(
    'first response, cache hit and decoded image use one placeholder',
    (tester) async {
      Widget image(int? frame, bool sync) => host(
        Builder(
          builder:
              (context) => CdlProLoader.imageFrame(
                context,
                const Text('ready'),
                frame,
                sync,
              ),
        ),
      );
      await tester.pumpWidget(image(null, false));
      expect(find.byType(CdlProLoader), findsOneWidget);
      await tester.pumpWidget(image(0, false));
      await tester.pumpAndSettle();
      expect(find.text('ready'), findsOneWidget);
      await tester.pumpWidget(image(0, true));
      expect(find.byType(CdlProLoader), findsNothing);
    },
  );

  testWidgets(
    'real image bytes drive progress and completed images replace loader',
    (tester) async {
      Widget image(ImageChunkEvent? event) => host(
        Builder(
          builder:
              (context) => CdlProLoader.imageBuilder(
                context,
                const Text('ready'),
                event,
              ),
        ),
      );
      await tester.pumpWidget(
        image(
          const ImageChunkEvent(
            cumulativeBytesLoaded: 3,
            expectedTotalBytes: 12,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<CdlProLoader>(find.byType(CdlProLoader)).value, .25);
      expect(tester.getSemantics(find.byType(CdlProLoader)).value, '25%');
      await tester.pumpWidget(
        image(
          const ImageChunkEvent(
            cumulativeBytesLoaded: 3,
            expectedTotalBytes: 0,
          ),
        ),
      );
      expect(
        tester.widget<CdlProLoader>(find.byType(CdlProLoader)).value,
        isNull,
      );
      await tester.pumpWidget(image(null));
      await tester.pumpAndSettle();
      expect(find.byType(CdlProLoader), findsNothing);
      expect(find.text('ready'), findsOneWidget);
    },
  );
}
