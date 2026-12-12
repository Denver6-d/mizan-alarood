// The input and output of the Shakkala model, against what the reference
// implementation (the spike, ONNX Runtime from Python) gave for five verses
// of set A: test/fixtures/shakkala_reference.json, written by
// tool/shakkala/export_reference.py.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:arood_engine/arood_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/features/analyzer/suggest/model_licenses.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala_model.dart';
import 'package:mizan_alarood/features/analyzer/suggest/shakkala_vocabulary.dart';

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
    String textOf(String name) => entries!
        .firstWhere((e) => e.packages.contains(name))
        .paragraphs
        .map((p) => p.text)
        .join(' ');
    expect(modelLicenseAssets.keys, ['Shakkala', 'ONNX Runtime']);
    expect(textOf('Shakkala'), contains('Copyright (c) 2017 Shakkala Project'));
    expect(textOf('Shakkala'), contains('The MIT License'));
    expect(textOf('ONNX Runtime'), contains('Microsoft Corporation'));
    expect(File('assets/models/shakkala_v3.onnx').lengthSync(), 10171485);
  });

  group('the model, run here with ONNX Runtime through FFI', () {
    late ShakkalaModel model;
    setUpAll(() {
      model = ShakkalaModel.fromBytes(
        Uint8List.fromList(File(Shakkala.asset).readAsBytesSync()),
      );
    });
    tearDownAll(() => model.close());

    test('gives what the reference gave, within 1e-4', () {
      for (final r in references) {
        expectRowsClose(model.run(r.line), r.raw, 1e-4, reason: r.line);
      }
    });

    test('and, folded, the rows of the engine fixture', () {
      for (final r in references) {
        expectRowsClose(
          model.classProbabilities(r.line),
          fixtureRows(r.fixtureIndex),
          1e-4,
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
