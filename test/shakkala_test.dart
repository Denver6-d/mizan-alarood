// The input and output of the Shakkala model, against what the original
// float32 Keras model gave for five verses of set A:
// test/fixtures/shakkala_reference.json, written by
// tool/shakkala/export_reference.py. The app runs the float16 TFLite
// conversion of the same model, with LiteRT.
import 'dart:convert';
import 'dart:io';

import 'package:arood_engine/arood_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/features/analyzer/suggest/model_licenses.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala_model.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala_vocabulary.dart';
import 'package:mizan_alarood/features/analyzer/suggest/suggestion.dart';

class Reference {
  Reference(Map<String, Object?> json)
    : fixtureIndex = json['fixtureIndex']! as int,
      line = json['line']! as String,
      ids = (json['ids']! as List).cast<int>(),
      raw = [
        for (final row in json['raw']! as List)
          [for (final p in row as List) (p as num).toDouble()],
      ];

  final int fixtureIndex;
  final String line;
  final List<int> ids;
  final List<List<double>> raw;
}

final List<Reference> references = [
  for (final r in jsonDecode(
    File('test/fixtures/shakkala_reference.json').readAsStringSync(),
  ) as List)
    Reference(r as Map<String, Object?>),
];

/// The folded rows the engine's fixture holds for verse [n] (rounded to 4
/// decimals there).
List<List<double>> fixtureRows(int n) {
  final fixture = jsonDecode(
    File('packages/arood_engine/test/fixtures/guided_set_a.json')
        .readAsStringSync(),
  ) as Map;
  final verse = (fixture['verses'] as List)[n] as Map;
  return [
    for (final row in verse['probs'] as List)
      [for (final p in row as List) (p as num).toDouble()],
  ];
}

Map _verse(int n) =>
    ((jsonDecode(
              File('packages/arood_engine/test/fixtures/guided_set_a.json')
                  .readAsStringSync(),
            ) as Map)['verses']
            as List)[n]
        as Map;

/// What the reference chose for verse [n] of the engine fixture.
Map<String, Object?> fixtureSpike(int n) =>
    (_verse(n)['spike'] as Map).cast<String, Object?>();

/// The halves of verse [n] of the engine fixture, without their marks.
({String sadr, String ajuz}) fixtureHalves(int n) =>
    (sadr: _verse(n)['sadr'] as String, ajuz: _verse(n)['ajuz'] as String);

void expectRowsClose(
  List<List<double>> actual,
  List<List<double>> expected,
  double tolerance, {
  String reason = '',
}) {
  expect(actual, hasLength(expected.length), reason: reason);
  for (var i = 0; i < expected.length; i++) {
    expect(actual[i], hasLength(expected[i].length), reason: '$reason row $i');
    for (var k = 0; k < expected[i].length; k++) {
      expect(
        actual[i][k],
        closeTo(expected[i][k], tolerance),
        reason: '$reason row $i class $k',
      );
    }
  }
}

void main() {
  test('the reference covers five verses, a single line among them', () {
    expect(references, hasLength(5));
    expect(references.where((r) => !r.line.contains(' ', 20)), isNotEmpty);
    for (final r in references) {
      expect(r.raw, hasLength(r.line.length));
      for (final row in r.raw) {
        expect(row, hasLength(Shakkala.outputClasses));
      }
    }
  });

  group('the vocabulary', () {
    test('has the 116 characters and the four tokens of the model', () {
      expect(shakkalaVocabulary, hasLength(116));
      expect(
        [shakkalaPad, shakkalaUnknown, shakkalaGo, shakkalaEos],
        [0, 1, 2, 3],
      );
      final ids = shakkalaVocabulary.values.toSet();
      expect(ids, hasLength(116), reason: 'no two characters share an id');
      // Ids run to 120; 0 to 3 are the tokens and 4 is not used.
      expect(ids.reduce((a, b) => a > b ? a : b), 120);
      expect(ids.intersection({0, 1, 2, 3, 4}), isEmpty);
    });

    test('encodes each verse as the reference did', () {
      for (final r in references) {
        expect(Shakkala.encode(r.line), r.ids, reason: r.line);
      }
    });

    test('a character it does not know is the unknown token', () {
      expect(Shakkala.encode('a€'), [shakkalaUnknown, shakkalaUnknown]);
      expect(Shakkala.encode(''), isEmpty);
    });
  });

  group('the folding of the 28 outputs', () {
    test('the tokens and the tatweel are no mark; a shadda goes with its '
        'vowel in either order', () {
      expect(shakkalaFolding, hasLength(Shakkala.outputClasses));
      expect(shakkalaFolding.take(5), everyElement(TashkeelClass.none));
      expect(shakkalaFolding[8], TashkeelClass.none);
      // 7 and 16: fatha + shadda, shadda + fatha.
      expect(shakkalaFolding[7], TashkeelClass.shaddaFatha);
      expect(shakkalaFolding[16], TashkeelClass.shaddaFatha);
      // 11: sukun + shadda is a shadda; 27: shadda twice.
      expect(shakkalaFolding[11], TashkeelClass.shadda);
      expect(shakkalaFolding[27], TashkeelClass.shadda);
      // Every class of the engine is reached.
      expect(shakkalaFolding.toSet(), TashkeelClass.values.toSet());
    });

    test('the raw rows of the reference fold to the rows of the engine '
        'fixture, within 1e-4', () {
      for (final r in references) {
        final folded = [for (final row in r.raw) Shakkala.fold(row)];
        expectRowsClose(
          folded,
          fixtureRows(r.fixtureIndex),
          1e-4,
          reason: r.line,
        );
      }
    });

    test('a row that is not 28 long is refused', () {
      expect(() => Shakkala.fold([1, 0]), throwsArgumentError);
    });
  });

  testWidgets('the licenses of the model and of its runtime are shown', (
    tester,
  ) async {
    registerModelLicenses();
    final entries = await tester.runAsync(
      () => LicenseRegistry.licenses.toList(),
    );
    List<String> textsOf(String name) => [
      for (final e in entries!.where((e) => e.packages.contains(name)))
        e.paragraphs.map((p) => p.text).join(' '),
    ];
    expect(modelLicenseAssets.map((e) => e.$1), [
      'Shakkala',
      'LiteRT',
      'LiteRT',
    ]);
    final shakkala = textsOf('Shakkala').single;
    expect(shakkala, contains('Copyright (c) 2017 Shakkala Project'));
    expect(shakkala, contains('The MIT License'));
    final litert = textsOf('LiteRT');
    expect(litert, hasLength(2));
    expect(litert[0], contains('Apache License'));
    // The notices of the third-party code compiled into LiteRT.
    expect(litert[1].length, greaterThan(100000));
    expect(File(Shakkala.asset).lengthSync(), 5441184);
  });

  group('the model, float16, run here with LiteRT through FFI', () {
    late ShakkalaModel model;
    setUpAll(() {
      model = ShakkalaModel.fromBytes(
        Uint8List.fromList(File(Shakkala.asset).readAsBytesSync()),
      );
    });
    tearDownAll(() => model.close());

    // Float16 weights: the outputs move by at most 1e-3 on the 330 verses
    // the conversion was evaluated on.
    test('gives what the float32 reference gave, within 2e-3', () {
      for (final r in references) {
        expectRowsClose(model.run(r.line), r.raw, 2e-3, reason: r.line);
      }
    });

    test('and, folded, the rows of the engine fixture, within 2e-3', () {
      for (final r in references) {
        expectRowsClose(
          model.classProbabilities(r.line),
          fixtureRows(r.fixtureIndex),
          2e-3,
          reason: r.line,
        );
      }
    });

    test('and the guided search decides as it did on the float32 rows, the '
        'second search where the first found nothing', () {
      for (final r in references) {
        final spike = fixtureSpike(r.fixtureIndex);
        final halves = fixtureHalves(r.fixtureIndex);
        final s = suggestTashkeel(model, halves.sadr, halves.ajuz);
        if (spike['confidence'] == 'none') {
          // What the first search could not read, the second finds: the
          // true meter, as likely.
          expect(s.state, SuggestionState.likely, reason: r.line);
          expect(
            s.readings.single.meter,
            _verse(r.fixtureIndex)['meter'],
            reason: r.line,
          );
          continue;
        }
        expect(
          switch (s.state) {
            SuggestionState.certain => 'certain',
            SuggestionState.likely => 'likely',
            _ => 'none',
          },
          spike['confidence'],
          reason: r.line,
        );
        expect(
          [for (final reading in s.readings) reading.meter],
          (spike['top2']! as List).cast<String>(),
          reason: r.line,
        );
      }
    });

    test('refuses a line longer than it takes', () {
      expect(
        () => model.run('ب' * (Shakkala.maxLength + 1)),
        throwsArgumentError,
      );
      expect(model.run('ب' * Shakkala.maxLength), hasLength(315));
    });
  });
}
