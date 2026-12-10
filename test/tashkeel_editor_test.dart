import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/features/analyzer/tashkeel/tashkeel_editor.dart';

// Marks are spelled by name so that every string below can be read.
final String fatha = TashkeelMark.fatha.char;
final String damma = TashkeelMark.damma.char;
final String kasra = TashkeelMark.kasra.char;
final String sukun = TashkeelMark.sukun.char;
final String shadda = TashkeelMark.shadda.char;
final String fathatan = TashkeelMark.fathatan.char;
final String dammatan = TashkeelMark.dammatan.char;
final String kasratan = TashkeelMark.kasratan.char;
final String daggerAlif = String.fromCharCode(0x0670);

TashkeelEdit apply(String text, int cursor, TashkeelMark mark) =>
    TashkeelEditor.apply(text, cursor, mark);

void main() {
  group('the marks', () {
    test('are the eight of the toolbar, in its order', () {
      expect(TashkeelMark.values.map((m) => m.label), [
        'فتحة',
        'ضمة',
        'كسرة',
        'سكون',
        'شدة',
        'تنوين فتح',
        'تنوين ضم',
        'تنوين كسر',
      ]);
    });

    test('each is one combining character', () {
      expect(TashkeelMark.values.map((m) => m.codeUnit), [
        0x064E,
        0x064F,
        0x0650,
        0x0652,
        0x0651,
        0x064B,
        0x064C,
        0x064D,
      ]);
      for (final mark in TashkeelMark.values) {
        expect(mark.char, hasLength(1));
        expect(mark.sample, 'ـ${mark.char}');
      }
    });
  });

  group('inserting', () {
    test('a haraka goes after the letter before the cursor', () {
      expect(apply('كتب', 1, TashkeelMark.fatha), TashkeelEdit('ك$fathaتب', 2));
      expect(apply('كتب', 3, TashkeelMark.damma), TashkeelEdit('كتب$damma', 4));
      expect(apply('كتب', 2, TashkeelMark.kasra), TashkeelEdit('كت$kasraب', 3));
    });

    test('every mark can be put on a bare letter', () {
      for (final mark in TashkeelMark.values) {
        expect(apply('ب', 1, mark), TashkeelEdit('ب${mark.char}', 2));
      }
    });

    test('the rest of the text is left alone', () {
      final text = 'قِفَا نبك';
      final edit = apply(text, text.length - 1, TashkeelMark.sukun);
      expect(edit.text, 'قِفَا نب$sukunك');
      expect(edit.cursor, text.length);
    });
  });

  group('replacing', () {
    test('a new haraka replaces the one the letter has', () {
      expect(
        apply('ك$fathaتب', 2, TashkeelMark.damma),
        TashkeelEdit('ك$dammaتب', 2),
      );
      expect(
        apply('ك$dammaتب', 2, TashkeelMark.kasra),
        TashkeelEdit('ك$kasraتب', 2),
      );
    });

    test('sukun and tanween replace a haraka, and are replaced by one', () {
      expect(apply('ب$fatha', 2, TashkeelMark.sukun).text, 'ب$sukun');
      expect(apply('ب$sukun', 2, TashkeelMark.kasra).text, 'ب$kasra');
      expect(apply('ب$damma', 2, TashkeelMark.dammatan).text, 'ب$dammatan');
      expect(apply('ب$dammatan', 2, TashkeelMark.fathatan).text, 'ب$fathatan');
      expect(apply('ب$fathatan', 2, TashkeelMark.kasratan).text, 'ب$kasratan');
      expect(apply('ب$kasratan', 2, TashkeelMark.fatha).text, 'ب$fatha');
    });

    test('the same haraka twice leaves one', () {
      expect(
        apply('ب$fatha', 2, TashkeelMark.fatha),
        TashkeelEdit('ب$fatha', 2),
      );
    });

    test('a letter never ends up with two harakat', () {
      var edit = const TashkeelEdit('ب', 1);
      for (final mark in TashkeelMark.values) {
        if (mark == TashkeelMark.shadda) continue;
        edit = apply(edit.text, edit.cursor, mark);
        expect(edit.text, 'ب${mark.char}');
        expect(edit.cursor, 2);
      }
    });
  });

  group('shadda', () {
    test('lives beside a haraka', () {
      final doubled = apply('مد', 2, TashkeelMark.shadda);
      expect(doubled, TashkeelEdit('مد$shadda', 3));
      final vowelled = apply(doubled.text, doubled.cursor, TashkeelMark.fatha);
      expect(vowelled, TashkeelEdit('مد$shadda$fatha', 4));
    });

    test('is written before the haraka whichever is typed first', () {
      final vowelled = apply('مد', 2, TashkeelMark.fatha);
      expect(vowelled, TashkeelEdit('مد$fatha', 3));
      final doubled = apply(
        vowelled.text,
        vowelled.cursor,
        TashkeelMark.shadda,
      );
      expect(doubled, TashkeelEdit('مد$shadda$fatha', 4));
    });

    test('stays when the haraka is replaced', () {
      final text = 'رب$shadda$fatha';
      expect(
        apply(text, 4, TashkeelMark.kasra),
        TashkeelEdit('رب$shadda$kasra', 4),
      );
      expect(
        apply(text, 4, TashkeelMark.sukun),
        TashkeelEdit('رب$shadda$sukun', 4),
      );
      expect(apply(text, 4, TashkeelMark.kasratan).text, 'رب$shadda$kasratan');
    });

    test('is not doubled', () {
      expect(
        apply('د$shadda', 2, TashkeelMark.shadda),
        TashkeelEdit('د$shadda', 2),
      );
      expect(
        apply('د$shadda$fatha', 3, TashkeelMark.shadda),
        TashkeelEdit('د$shadda$fatha', 3),
      );
    });

    test('a haraka typed before the shadda in the text is put after it', () {
      // Text pasted in the other order is brought to the canonical one.
      expect(
        apply('د$fatha$shadda', 3, TashkeelMark.damma).text,
        'د$shadda$damma',
      );
      expect(
        apply('د$fatha$shadda', 3, TashkeelMark.shadda).text,
        'د$shadda$fatha',
      );
    });
  });

  group('the cursor among the marks of a letter', () {
    final text = 'مد$shadda$fathaت';

    test('right after the letter, before its marks', () {
      expect(
        apply(text, 2, TashkeelMark.damma),
        TashkeelEdit('مد$shadda$dammaت', 4),
      );
    });

    test('between the shadda and the haraka', () {
      expect(
        apply(text, 3, TashkeelMark.damma),
        TashkeelEdit('مد$shadda$dammaت', 4),
      );
    });

    test('after all of them', () {
      expect(
        apply(text, 4, TashkeelMark.damma),
        TashkeelEdit('مد$shadda$dammaت', 4),
      );
    });

    test('the marks of the next letter are not touched', () {
      final two = 'ب$fathaت$kasra';
      expect(apply(two, 2, TashkeelMark.damma).text, 'ب$dammaت$kasra');
      expect(apply(two, 4, TashkeelMark.damma).text, 'ب$fathaت$damma');
    });

    test('a dagger alif is kept, after the haraka', () {
      final text = 'ه$fatha$daggerAlifذا';
      expect(apply(text, 3, TashkeelMark.fatha).text, text);
      expect(
        apply(text, 3, TashkeelMark.shadda).text,
        'ه$shadda$fatha$daggerAlifذا',
      );
    });
  });

  group('with no letter before the cursor nothing happens', () {
    void expectUnchanged(String text, int cursor) {
      for (final mark in TashkeelMark.values) {
        expect(
          apply(text, cursor, mark),
          TashkeelEdit(text, cursor),
          reason: '"$text" at $cursor',
        );
      }
    }

    test('empty text', () => expectUnchanged('', 0));
    test('the start of the text', () => expectUnchanged('كتب', 0));
    test('after a space', () => expectUnchanged('قفا نبك', 4));
    test(
      'after a mark that follows a space',
      () => expectUnchanged(' $fatha', 2),
    );
    test('after a Latin letter or a digit', () {
      expectUnchanged('ab', 2);
      expectUnchanged('12', 1);
    });
    test('after punctuation or a tatweel', () {
      expectUnchanged('قال:', 4);
      expectUnchanged('كـ', 2);
    });
    test('a cursor outside the text', () {
      expectUnchanged('كتب', -1);
      expectUnchanged('كتب', 4);
    });
  });

  test('typing a whole word mark by mark', () {
    // قَدَّمَ: each letter typed, then its marks.
    var edit = const TashkeelEdit('', 0);
    void type(String letter) {
      final text = edit.text.replaceRange(edit.cursor, edit.cursor, letter);
      edit = TashkeelEdit(text, edit.cursor + letter.length);
    }

    void mark(TashkeelMark m) => edit = apply(edit.text, edit.cursor, m);

    type('ق');
    mark(TashkeelMark.fatha);
    type('د');
    mark(TashkeelMark.fatha);
    mark(TashkeelMark.shadda);
    type('م');
    mark(TashkeelMark.damma);
    mark(TashkeelMark.fatha);
    expect(edit.text, 'ق$fathaد$shadda$fathaم$fatha');
    expect(edit.cursor, edit.text.length);
  });
  group('marksAt', () {
    final fatha = TashkeelMark.fatha.char;
    final shadda = TashkeelMark.shadda.char;
    final kasratan = TashkeelMark.kasratan.char;

    test('a bare letter carries none', () {
      expect(TashkeelEditor.marksAt('مد', 2), isEmpty);
      expect(TashkeelEditor.marksAt('مد', 1), isEmpty);
    });

    test('names the marks of the letter before the cursor', () {
      final text = 'مَد$shadda$fatha';
      expect(TashkeelEditor.marksAt(text, text.length), {
        TashkeelMark.shadda,
        TashkeelMark.fatha,
      });
      expect(TashkeelEditor.marksAt('كتابٍ'.replaceAll('ٍ', kasratan), 5), {
        TashkeelMark.kasratan,
      });
    });

    test('wherever the cursor stands among those marks', () {
      final text = 'مد$shadda$fatha';
      for (final cursor in [2, 3, 4]) {
        expect(TashkeelEditor.marksAt(text, cursor), {
          TashkeelMark.shadda,
          TashkeelMark.fatha,
        }, reason: 'cursor at $cursor');
      }
      // Before the letter itself: the marks are those of the one before.
      expect(TashkeelEditor.marksAt(text, 1), isEmpty);
    });

    test('is empty with no Arabic letter before the cursor', () {
      expect(TashkeelEditor.marksAt('', 0), isEmpty);
      expect(TashkeelEditor.marksAt('مد', 0), isEmpty);
      expect(TashkeelEditor.marksAt('ab', 2), isEmpty);
      expect(TashkeelEditor.marksAt('مد ', 3), isEmpty);
      expect(TashkeelEditor.marksAt('مد', 9), isEmpty);
      expect(TashkeelEditor.marksAt('مد', -1), isEmpty);
    });

    test('agrees with what apply() has just written', () {
      for (final mark in TashkeelMark.values) {
        final edit = TashkeelEditor.apply('مد', 2, mark);
        expect(TashkeelEditor.marksAt(edit.text, edit.cursor), {
          mark,
        }, reason: mark.label);
      }
    });
  });
}
