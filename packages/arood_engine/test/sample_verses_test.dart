import 'package:arood_engine/arood_engine.dart';
import 'package:test/test.dart';

import 'meter_verses.dart';
import 'verses.dart';

void main() {
  // Every verse the other tests analyze, with its meter.
  final tested = <String, String>{
    for (final verse in verses) '${verse.sadr}|${verse.ajuz}': verse.meter,
    for (final verse in knownVerses) '${verse.sadr}|${verse.ajuz}': verse.meter,
  };

  test('every sample is a tested verse, with the same meter', () {
    for (final sample in sampleVerses) {
      expect(
        tested['${sample.sadr}|${sample.ajuz}'],
        sample.meter,
        reason: sample.sadr,
      );
    }
  });

  test('every sample has two halves and is analyzed as its meter', () {
    for (final sample in sampleVerses) {
      expect(sample.sadr, isNotEmpty);
      expect(sample.ajuz, isNotEmpty);
      expect(sample.poet, isNotEmpty);
      final analysis = analyzeVerse(sample.sadr, sample.ajuz);
      expect(analysis.best?.meter.name, sample.meter, reason: sample.sadr);
    }
  });

  test('the samples cover the sixteen meters', () {
    expect(
      {for (final sample in sampleVerses) sample.meter},
      {for (final meter in meters) meter.name},
    );
  });

  test('no sample comes twice', () {
    expect({for (final sample in sampleVerses) sample.sadr}, hasLength(22));
    expect(sampleVerses, hasLength(22));
  });
}
