import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/input/sample_verses.dart';
import 'package:mizan_alarood/features/analyzer/tashkeel/tashkeel_editor.dart';
import 'package:mizan_alarood/features/analyzer/verse_text.dart';
import 'package:mizan_alarood/features/analyzer/tashkeel/tashkeel_toolbar.dart';

import 'helpers.dart';

String textOf(WidgetTester tester, Key field) =>
    tester.widget<TextField>(find.byKey(field)).controller!.text;

void main() {
  testWidgets('the app is Arabic and right-to-left', (tester) async {
    await pumpApp(tester);
    final context = tester.element(find.byType(InputScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Localizations.localeOf(context), const Locale('ar'));
    expect(find.text(Strings.analyzerTab), findsWidgets);
  });

  testWidgets('the card has two labeled verse fields and the button', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text(Strings.sadr), findsOneWidget);
    expect(find.text(Strings.ajuz), findsOneWidget);
    expect(find.widgetWithText(FilledButton, Strings.analyze), findsOneWidget);

    final field = tester.widget<TextField>(find.byKey(InputScreen.sadrField));
    expect(field.style!.fontFamily, AppFonts.verse);
    expect(field.style!.fontSize, 20);
    expect(field.maxLines, greaterThan(1));
  });

  group('empty fields', () {
    testWidgets('both empty: an error under each, and no analysis', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.analyzeButton));
      await tester.pumpAndSettle();

      expect(find.text(Strings.sadrMissing), findsOneWidget);
      expect(find.text(Strings.ajuzMissing), findsOneWidget);
      expect(find.byType(InputScreen), findsOneWidget);
    });

    testWidgets('only the second half missing', (tester) async {
      await pumpApp(tester);
      await tester.enterText(find.byKey(InputScreen.sadrField), 'قِفَا نَبْكِ');
      await tester.tap(find.byKey(InputScreen.analyzeButton));
      await tester.pumpAndSettle();

      expect(find.text(Strings.sadrMissing), findsNothing);
      expect(find.text(Strings.ajuzMissing), findsOneWidget);
      expect(find.byType(InputScreen), findsOneWidget);
    });

    testWidgets('spaces alone count as empty', (tester) async {
      await pumpApp(tester);
      await tester.enterText(find.byKey(InputScreen.sadrField), '   ');
      await tester.enterText(find.byKey(InputScreen.ajuzField), 'فَحَوْمَلِ');
      await tester.tap(find.byKey(InputScreen.analyzeButton));
      await tester.pumpAndSettle();

      expect(find.text(Strings.sadrMissing), findsOneWidget);
      expect(find.text(Strings.ajuzMissing), findsNothing);
    });

    testWidgets('an error goes away once the field is filled', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.analyzeButton));
      await tester.pumpAndSettle();
      expect(find.text(Strings.sadrMissing), findsOneWidget);

      await tester.tap(find.byKey(InputScreen.sampleButton));
      await tester.pumpAndSettle();
      expect(find.text(Strings.sadrMissing), findsNothing);
      expect(find.text(Strings.ajuzMissing), findsNothing);
    });
  });

  testWidgets('«جرّب بيتاً» fills both fields with a sample verse', (
    tester,
  ) async {
    await pumpApp(
      tester,
      overrides: [randomProvider.overrideWithValue(Random(7))],
    );
    expect(textOf(tester, InputScreen.sadrField), isEmpty);

    await tester.tap(find.byKey(InputScreen.sampleButton));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(InputScreen)),
    );
    final samples = container.read(sampleVersesProvider);
    final filled = VerseText(
      textOf(tester, InputScreen.sadrField),
      textOf(tester, InputScreen.ajuzField),
    );
    expect(samples, contains(filled));
    expect(samples.length, greaterThanOrEqualTo(16));
  });

  group('the tashkeel toolbar', () {
    testWidgets('shows only while a verse field has the focus', (tester) async {
      await pumpApp(tester);
      expect(find.byType(TashkeelToolbar), findsNothing);

      await tester.tap(find.byKey(InputScreen.sadrField));
      await tester.pumpAndSettle();
      expect(find.byType(TashkeelToolbar), findsOneWidget);

      await tester.tap(find.byKey(InputScreen.ajuzField));
      await tester.pumpAndSettle();
      expect(find.byType(TashkeelToolbar), findsOneWidget);

      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(find.byType(TashkeelToolbar), findsNothing);
    });

    testWidgets('has eight labeled buttons of at least 44 by 44', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.sadrField));
      await tester.pumpAndSettle();

      for (final mark in TashkeelMark.values) {
        final button = find.byKey(ValueKey(mark));
        expect(button, findsOneWidget);
        final size = tester.getSize(button);
        expect(size.width, greaterThanOrEqualTo(44), reason: mark.label);
        expect(size.height, greaterThanOrEqualTo(44), reason: mark.label);
        expect(find.bySemanticsLabel(mark.label), findsOneWidget);
      }
      semantics.dispose();
    });

    testWidgets('puts the mark on the letter before the cursor', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.sadrField));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(InputScreen.sadrField), 'مد');

      await tester.tap(find.byKey(const ValueKey(TashkeelMark.fatha)));
      await tester.pump();
      final fatha = TashkeelMark.fatha.char;
      final shadda = TashkeelMark.shadda.char;
      expect(textOf(tester, InputScreen.sadrField), 'مد$fatha');

      // A shadda joins the haraka, before it; a new haraka replaces the old.
      await tester.tap(find.byKey(const ValueKey(TashkeelMark.shadda)));
      await tester.pump();
      expect(textOf(tester, InputScreen.sadrField), 'مد$shadda$fatha');

      await tester.tap(find.byKey(const ValueKey(TashkeelMark.damma)));
      await tester.pump();
      expect(
        textOf(tester, InputScreen.sadrField),
        'مد$shadda${TashkeelMark.damma.char}',
      );

      // The field keeps the focus, and the cursor is after the marks.
      final field = tester.widget<TextField>(find.byKey(InputScreen.sadrField));
      expect(field.focusNode!.hasFocus, isTrue);
      expect(field.controller!.selection.baseOffset, 4);
      expect(textOf(tester, InputScreen.ajuzField), isEmpty);
    });

    testWidgets('does nothing in an empty field', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.ajuzField));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey(TashkeelMark.kasra)));
      await tester.pump();
      expect(textOf(tester, InputScreen.ajuzField), isEmpty);
    });
  });
}
