import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/core/theme/app_theme.dart';
import 'package:mizan_alarood/core/widgets/app_card.dart';
import 'package:mizan_alarood/core/widgets/app_top_bar.dart';
import 'package:mizan_alarood/core/widgets/buttons.dart';
import 'package:mizan_alarood/features/analyzer/input/input_screen.dart';
import 'package:mizan_alarood/features/analyzer/input/verse_draft.dart';
import 'package:mizan_alarood/features/analyzer/result/result_screen.dart';
import 'package:mizan_alarood/features/analyzer/input/sample_verses.dart';
import 'package:mizan_alarood/features/analyzer/tashkeel/tashkeel_editor.dart';
import 'package:mizan_alarood/features/analyzer/verse_text.dart';
import 'package:mizan_alarood/features/analyzer/tashkeel/tashkeel_toolbar.dart';

import 'helpers.dart';

String textOf(WidgetTester tester, Key field) =>
    tester.widget<TextField>(find.byKey(field)).controller!.text;

extension<T extends Object> on T {
  R let<R>(R Function(T value) convert) => convert(this);
}

void main() {
  testWidgets('the app is Arabic and right-to-left', (tester) async {
    await pumpApp(tester);
    final context = tester.element(find.byType(InputScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Localizations.localeOf(context), const Locale('ar'));
    expect(find.text(Strings.analyzerTab), findsWidgets);
  });

  testWidgets('the header names the place and leads to the settings', (
    tester,
  ) async {
    await pumpApp(tester);
    final title = tester.widget<Text>(
      find.descendant(
        of: find.byType(PageHeader),
        matching: find.text(Strings.analyzerTab),
      ),
    );
    expect(title.style!.fontSize, 24);
    expect(find.text(Strings.analyzerIntro), findsOneWidget);
    final settings = tester.widget<AppIconButton>(
      find.byKey(InputScreen.settingsButton),
    );
    expect(settings.icon, Icons.tune_outlined);
    expect(tester.getSize(find.byKey(InputScreen.settingsButton)).width, 44);
  });

  testWidgets('one card holds the two halves, a line between them', (
    tester,
  ) async {
    await pumpApp(tester);
    final card = find.byKey(InputScreen.verseCard);
    for (final key in [InputScreen.sadrField, InputScreen.ajuzField]) {
      expect(find.descendant(of: card, matching: find.byKey(key)), findsOne);
    }
    expect(
      find.descendant(of: card, matching: find.byType(CardDivider)),
      findsOneWidget,
    );
    expect(find.text(Strings.sadr), findsOneWidget);
    expect(find.text(Strings.ajuz), findsOneWidget);
    expect(find.text(Strings.sadrHint), findsOneWidget);
    expect(find.text(Strings.ajuzHint), findsOneWidget);

    final field = tester.widget<TextField>(find.byKey(InputScreen.sadrField));
    expect(field.style!.fontFamily, AppFonts.verse);
    expect(field.style!.fontSize, 20);
    expect(field.style!.fontSize! * field.style!.height!, closeTo(34, 0.01));
    expect(field.minLines, 2);
    expect(field.decoration!.border, InputBorder.none);
    expect(field.decoration!.hintStyle!.color, AppPalette.light.text3);
    // Two lines of 34 at rest.
    expect(tester.getSize(find.byKey(InputScreen.sadrField)).height, 68);
  });

  testWidgets('the label of the half being typed is in the primary color', (
    tester,
  ) async {
    await pumpApp(tester);
    Color? colorOf(Key label) =>
        tester.widget<Text>(find.byKey(label)).style!.color;
    expect(colorOf(InputScreen.sadrLabel), AppPalette.light.text2);
    expect(colorOf(InputScreen.ajuzLabel), AppPalette.light.text2);

    await tester.tap(find.byKey(InputScreen.ajuzField));
    await tester.pumpAndSettle();
    expect(colorOf(InputScreen.sadrLabel), AppPalette.light.text2);
    expect(colorOf(InputScreen.ajuzLabel), AppPalette.light.primary);
  });

  testWidgets('the button is 52 high and the sample button is centered', (
    tester,
  ) async {
    setScreen(tester, const Size(412, 915));
    await pumpApp(tester);
    final button = tester.getRect(find.byKey(InputScreen.analyzeButton));
    expect(button.height, 52);
    expect(button.left, 20);
    expect(button.right, 412 - 20);
    expect(
      find.descendant(
        of: find.byKey(InputScreen.analyzeButton),
        matching: find.text(Strings.analyze),
      ),
      findsOneWidget,
    );

    final sample = find.byKey(InputScreen.sampleButton);
    expect(tester.getCenter(sample).dx, 206);
    expect(tester.widget<AppTextButton>(sample).icon, Icons.casino_outlined);
    expect(
      find.descendant(of: sample, matching: find.text(Strings.trySample)),
      findsOneWidget,
    );
  });

  group('empty fields', () {
    bool focused(WidgetTester tester, Key field) =>
        tester.widget<TextField>(find.byKey(field)).focusNode!.hasFocus;

    final caption = find.byKey(InputScreen.missingHalfCaption);
    String? captionText(WidgetTester tester) =>
        caption.evaluate().isEmpty ? null : tester.widget<Text>(caption).data;

    Future<void> press(WidgetTester tester) async {
      await tester.tap(find.byKey(InputScreen.analyzeButton));
      await tester.pumpAndSettle();
    }

    testWidgets('nothing is said before «زِنِ البيت» is pressed', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(caption, findsNothing);
    });

    testWidgets('both empty: the first half takes the focus and is named', (
      tester,
    ) async {
      setScreen(tester, const Size(412, 915));
      await pumpApp(tester);
      await press(tester);

      expect(focused(tester, InputScreen.sadrField), isTrue);
      expect(find.byType(ResultScreen), findsNothing);
      expect(captionText(tester), 'اكتب الصدر ليكتمل البيت');

      // A caption in the second text color, never in the danger color.
      final style = tester.widget<Text>(caption).style!;
      expect(style.color, AppPalette.light.text2);
      expect(style.color, isNot(AppPalette.light.danger));
      expect(style.fontSize, 12);
      // Under the card, above the button.
      final card = tester.getRect(find.byKey(InputScreen.verseCard));
      final button = tester.getRect(find.byKey(InputScreen.analyzeButton));
      final shown = tester.getRect(caption);
      expect(shown.top, greaterThanOrEqualTo(card.bottom));
      expect(shown.bottom, lessThanOrEqualTo(button.top));
    });

    testWidgets('only the second half missing: it takes the focus and is '
        'named', (tester) async {
      await pumpApp(tester);
      await tester.enterText(find.byKey(InputScreen.sadrField), 'قِفَا نَبْكِ');
      await press(tester);

      expect(focused(tester, InputScreen.ajuzField), isTrue);
      expect(find.byType(ResultScreen), findsNothing);
      expect(captionText(tester), 'اكتب العجز ليكتمل البيت');
    });

    testWidgets('spaces alone count as empty', (tester) async {
      await pumpApp(tester);
      await tester.enterText(find.byKey(InputScreen.sadrField), '   ');
      await tester.enterText(find.byKey(InputScreen.ajuzField), 'فَحَوْمَلِ');
      await press(tester);

      expect(focused(tester, InputScreen.sadrField), isTrue);
      expect(find.byType(ResultScreen), findsNothing);
      expect(captionText(tester), Strings.sadrMissing);
    });

    testWidgets('the caption goes once the user types', (tester) async {
      await pumpApp(tester);
      await press(tester);
      expect(captionText(tester), Strings.sadrMissing);

      // Moving about is not typing: the caption stays.
      await tester.tap(find.byKey(InputScreen.ajuzField));
      await tester.pumpAndSettle();
      expect(captionText(tester), Strings.sadrMissing);

      await tester.enterText(find.byKey(InputScreen.sadrField), 'قِفَا');
      await tester.pumpAndSettle();
      expect(caption, findsNothing);

      // Pressed again with the second half empty: that half is named.
      await press(tester);
      expect(captionText(tester), Strings.ajuzMissing);
      await tester.enterText(find.byKey(InputScreen.ajuzField), 'بِسِقْطِ');
      await tester.pumpAndSettle();
      expect(caption, findsNothing);
    });

    testWidgets('a sample verse fills both halves and the caption goes', (
      tester,
    ) async {
      await pumpApp(tester);
      await press(tester);
      expect(caption, findsOneWidget);
      await tester.tap(find.byKey(InputScreen.sampleButton));
      await tester.pumpAndSettle();
      expect(caption, findsNothing);
    });
  });

  testWidgets('a draft is put in the fields, the cursor where it asks', (
    tester,
  ) async {
    await pumpApp(tester);
    const verse = VerseText('قِفَا نَبْكِ من ذكرى', 'بِسِقْطِ اللِّوَى');
    containerOf(tester)
        .read(verseDraftProvider.notifier)
        .show(VerseDraft.atWord(verse, half: 0, word: 2));
    await tester.pumpAndSettle();

    expect(textOf(tester, InputScreen.sadrField), verse.sadr);
    expect(textOf(tester, InputScreen.ajuzField), verse.ajuz);
    final field = tester.widget<TextField>(find.byKey(InputScreen.sadrField));
    expect(field.focusNode!.hasFocus, isTrue);
    // Right after the first letter of «من».
    final cursor = field.controller!.selection.baseOffset;
    expect(verse.sadr.substring(cursor - 1, cursor + 1), 'من');
    expect(containerOf(tester).read(verseDraftProvider), isNull);
    // The keyboard comes up with the focus, and the toolbar with it.
    await openKeyboard(tester);
    expect(find.byType(TashkeelToolbar), findsOneWidget);
  });

  testWidgets('«جرّب بيتاً مشهوراً» fills both fields with a sample verse', (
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
    testWidgets('shows while a verse field has the focus and the keyboard '
        'is up', (tester) async {
      await pumpApp(tester);
      expect(find.byType(TashkeelToolbar), findsNothing);

      await tester.tap(find.byKey(InputScreen.sadrField));
      await tester.pumpAndSettle();
      // The focus alone is not enough: the keyboard is not up yet.
      expect(find.byType(TashkeelToolbar), findsNothing);
      await openKeyboard(tester);
      expect(find.byType(TashkeelToolbar), findsOneWidget);

      await tester.tap(find.byKey(InputScreen.ajuzField));
      await tester.pumpAndSettle();
      expect(find.byType(TashkeelToolbar), findsOneWidget);

      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(find.byType(TashkeelToolbar), findsNothing);
    });

    testWidgets("goes with the keyboard when Android's back button closes "
        'it, the field keeping the focus, and comes back with it', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.sadrField));
      await tester.pumpAndSettle();
      await openKeyboard(tester);
      expect(find.byType(TashkeelToolbar), findsOneWidget);

      // The keyboard closes; the field still has the focus.
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byKey(InputScreen.sadrField));
      expect(field.focusNode!.hasFocus, isTrue);
      expect(find.byType(TashkeelToolbar), findsNothing);

      // A tap on the field brings the keyboard back, and the toolbar with it.
      await openKeyboard(tester);
      expect(find.byType(TashkeelToolbar), findsOneWidget);
    });

    testWidgets('has eight labeled keys of equal width, 48 high', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.sadrField));
      await tester.pumpAndSettle();
      await openKeyboard(tester);

      expect(TashkeelMark.values, hasLength(8));
      for (final mark in TashkeelMark.values) {
        final button = find.byKey(ValueKey(mark));
        expect(button, findsOneWidget);
        final size = tester.getSize(button);
        expect(size.width, 800 / 8, reason: mark.label);
        expect(size.height, 48, reason: mark.label);
        expect(find.bySemanticsLabel(mark.label), findsOneWidget);
        final text = tester.widget<Text>(
          find.descendant(of: button, matching: find.byType(Text)),
        );
        expect(text.style!.fontFamily, AppFonts.verse);
        expect(text.style!.fontSize, 26);
      }
      final toolbar = tester.widget<Material>(
        find.descendant(
          of: find.byType(TashkeelToolbar),
          matching: find.byType(Material),
        ),
      );
      expect(toolbar.color, AppPalette.light.surface);
      semantics.dispose();
    });

    testWidgets('lights the keys of the marks the letter carries', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.sadrField));
      await tester.pumpAndSettle();
      await openKeyboard(tester);
      await tester.enterText(find.byKey(InputScreen.sadrField), 'مد');

      Color? background(TashkeelMark mark) => tester
          .widget<Ink>(
            find.ancestor(
              of: find.byKey(ValueKey(mark)),
              matching: find.byType(Ink),
            ),
          )
          .decoration
          ?.let((decoration) => (decoration as BoxDecoration).color);
      Color? foreground(TashkeelMark mark) => tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(ValueKey(mark)),
              matching: find.byType(Text),
            ),
          )
          .style!
          .color;

      for (final mark in TashkeelMark.values) {
        expect(background(mark), isNull, reason: mark.label);
        expect(foreground(mark), AppPalette.light.text, reason: mark.label);
      }

      await tester.tap(find.byKey(const ValueKey(TashkeelMark.shadda)));
      await tester.pump();
      expect(background(TashkeelMark.shadda), AppPalette.light.primaryTint);
      expect(foreground(TashkeelMark.shadda), AppPalette.light.primary);
      expect(background(TashkeelMark.fatha), isNull);

      // A haraka beside the shadda: both keys are lit.
      await tester.tap(find.byKey(const ValueKey(TashkeelMark.fatha)));
      await tester.pump();
      expect(background(TashkeelMark.shadda), AppPalette.light.primaryTint);
      expect(background(TashkeelMark.fatha), AppPalette.light.primaryTint);
      expect(background(TashkeelMark.damma), isNull);

      // The cursor moves to a bare letter: nothing is lit.
      final field = tester.widget<TextField>(find.byKey(InputScreen.sadrField));
      field.controller!.selection = const TextSelection.collapsed(offset: 1);
      await tester.pump();
      for (final mark in TashkeelMark.values) {
        expect(background(mark), isNull, reason: mark.label);
      }
    });

    testWidgets('puts the mark on the letter before the cursor', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(InputScreen.sadrField));
      await tester.pumpAndSettle();
      await openKeyboard(tester);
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
      await openKeyboard(tester);
      await tester.tap(find.byKey(const ValueKey(TashkeelMark.kasra)));
      await tester.pump();
      expect(textOf(tester, InputScreen.ajuzField), isEmpty);
    });
  });
}
