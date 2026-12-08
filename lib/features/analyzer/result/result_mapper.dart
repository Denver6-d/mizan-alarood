/// The one place where engine results become what the result screen shows.
library;

import 'package:arood_engine/arood_engine.dart' as engine;

import '../../../core/strings.dart';
import '../verse_text.dart';
import 'foot_alignment.dart';
import 'result_models.dart';

/// Analyzes a verse and maps the result. This is what runs off the UI
/// thread.
AnalysisView analyzeToView(String sadr, String ajuz) =>
    ResultMapper.map(sadr, ajuz, engine.analyzeVerse(sadr, ajuz));

abstract final class ResultMapper {
  /// A verse to warm the engine with: analyzing it builds the tables every
  /// later analysis uses.
  static VerseText get warmUpVerse {
    final verse = engine.sampleVerses.first;
    return VerseText(verse.sadr, verse.ajuz);
  }

  static AnalysisView map(
    String sadr,
    String ajuz,
    engine.VerseAnalysis analysis,
  ) {
    final best = analysis.best;
    final report = analysis.breakReport;
    final hasAjuz = analysis.ajuz.units.isNotEmpty;

    final halves = <HalfView>[];
    BreakView? breakInfo;
    if (best != null) {
      halves.add(
        _fittingHalf(
          Strings.sadr,
          analysis.sadr,
          best.sadrReading,
          best.sadrFeet,
        ),
      );
      final ajuzReading = best.ajuzReading;
      if (ajuzReading != null) {
        halves.add(
          _fittingHalf(Strings.ajuz, analysis.ajuz, ajuzReading, best.ajuzFeet),
        );
      }
    } else if (report != null) {
      final mismatches = <MismatchView>[];
      void add(String title, engine.HalfResult half, engine.HalfBreak broken) {
        final view = _brokenHalf(title, half, broken);
        halves.add(view);
        final mismatch = _mismatch(view, half, broken);
        if (mismatch != null) mismatches.add(mismatch);
      }

      add(Strings.sadr, analysis.sadr, report.sadr);
      final ajuzBreak = report.ajuz;
      if (ajuzBreak != null) add(Strings.ajuz, analysis.ajuz, ajuzBreak);
      breakInfo = BreakView(
        nearest: '${report.meter.name} (${report.form.name})',
        mismatches: mismatches,
      );
    } else {
      // Nothing to scan: show the words as they are.
      halves.add(_plainHalf(Strings.sadr, analysis.sadr));
      if (hasAjuz) halves.add(_plainHalf(Strings.ajuz, analysis.ajuz));
    }

    final written = [
      ...analysis.sadr.ambiguities,
      ...analysis.ajuz.ambiguities,
    ];
    return AnalysisView(
      sadr: sadr,
      ajuz: ajuz,
      fit: best == null ? null : _fit(best, analysis.candidates),
      breakInfo: breakInfo,
      halves: halves,
      qafiya: _qafiya(analysis.qafiya),
      notes: [
        if (best != null && best.sadrReadingIndex != 0)
          _otherReading(Strings.sadr),
        if (best != null && best.ajuzReadingIndex != 0)
          _otherReading(Strings.ajuz),
        for (final note in written) writingNote(note.rule, note.word),
        for (final note in analysis.qafiya?.ambiguities ?? const [])
          qafiyaNote(note.kind, note.word),
      ],
      hasMissingHarakat: written.any(
        (note) =>
            note.rule == engine.AmbiguityRule.missingHaraka ||
            note.rule == engine.AmbiguityRule.shaddaWithoutHaraka,
      ),
    );
  }

  // --------------------------------------------------------------- fit ---

  static FitView _fit(
    engine.MeterCandidate best,
    List<engine.MeterCandidate> candidates,
  ) {
    String title(engine.MeterCandidate c) => '${c.meter.name} ${c.form.name}';
    final alternatives = <String>[];
    for (final candidate in candidates.skip(1)) {
      final name = title(candidate);
      if (name != title(best) && !alternatives.contains(name)) {
        alternatives.add(name);
      }
    }
    return FitView(
      meter: best.meter.name,
      form: best.form.name,
      arud: _lastFoot(best.arud),
      darb: _lastFoot(best.darb),
      isMusarra: best.isMusarra,
      alternatives: alternatives,
    );
  }

  /// مفاعلن (قبض), or just the name of an unchanged foot.
  static String _lastFoot(engine.ScannedFoot foot) => foot.changeNames.isEmpty
      ? foot.name
      : '${foot.name} (${foot.changeNames.join(Strings.changeSeparator)})';

  // ------------------------------------------------------------- halves ---

  static HalfView _fittingHalf(
    String title,
    engine.HalfResult half,
    engine.AroodReading reading,
    List<engine.ScannedFoot> feet,
  ) => HalfView(
    title: title,
    words: half.words,
    feet: [
      for (final foot in feet)
        _foot(reading, foot, start: foot.start, end: foot.end),
    ],
    arudiText: reading.aroodiText,
    symbols: reading.symbols,
    brokenWords: const {},
  );

  static HalfView _brokenHalf(
    String title,
    engine.HalfResult half,
    engine.HalfBreak broken,
  ) {
    final reading = broken.reading;
    final feet = broken.closestFeet;
    // A sound half fits its pattern symbol for symbol. A broken one is cut
    // along the shortest way from it to the pattern.
    final ranges = broken.isBroken
        ? alignToFeet(reading.symbols, [for (final foot in feet) foot.symbols])
        : [for (final foot in feet) (start: foot.start, end: foot.end)];
    final mismatch = broken.mismatch;
    return HalfView(
      title: title,
      words: half.words,
      feet: [
        for (var i = 0; i < feet.length; i++)
          _foot(reading, feet[i], start: ranges[i].start, end: ranges[i].end),
      ],
      arudiText: reading.aroodiText,
      symbols: reading.symbols,
      brokenWords: mismatch == null ? const {} : {mismatch.sourceWordIndex},
    );
  }

  static HalfView _plainHalf(String title, engine.HalfResult half) => HalfView(
    title: title,
    words: half.words,
    feet: const [],
    arudiText: half.aroodiText,
    symbols: half.symbols,
    brokenWords: const {},
  );

  /// The foot [foot] as the letters [start] to [end] of [reading] fill it.
  static FootView _foot(
    engine.AroodReading reading,
    engine.ScannedFoot foot, {
    required int start,
    required int end,
  }) {
    final units = reading.units.sublist(start, end);
    final piece = engine.AroodReading(units);
    final sound = piece.symbols == foot.symbols;
    return FootView(
      arudiText: piece.aroodiText,
      symbols: piece.symbols,
      name: foot.name,
      changes: foot.changeNames,
      tone: !sound
          ? FootTone.broken
          : (foot.changeNames.isEmpty ? FootTone.plain : FootTone.changed),
      wordIndexes: {for (final unit in units) unit.sourceWordIndex},
      expectedSymbols: foot.symbols,
    );
  }

  static MismatchView? _mismatch(
    HalfView view,
    engine.HalfResult half,
    engine.HalfBreak broken,
  ) {
    final mismatch = broken.mismatch;
    if (mismatch == null) return null;
    final foot = view.feet.firstWhere(
      (foot) => foot.tone == FootTone.broken,
      orElse: () => view.feet.last,
    );
    final word = mismatch.sourceWordIndex;
    return MismatchView(
      halfTitle: view.title,
      word: word >= 0 && word < half.words.length ? half.words[word] : '',
      kind: mismatch.kind.label,
      footName: foot.name,
      expectedSymbols: foot.expectedSymbols,
      actualSymbols: foot.symbols,
    );
  }

  // -------------------------------------------------------------- qafiya ---

  static QafiyaView? _qafiya(engine.Qafiya? qafiya) {
    if (qafiya == null) return null;
    String show(engine.QafiyaLetter letter) =>
        '${letter.letter}${letter.haraka?.mark ?? ''}';
    final roles = <(String, engine.QafiyaLetter?)>[
      (Strings.rawi, qafiya.rawi),
      (Strings.wasl, qafiya.wasl),
      (Strings.khuruj, qafiya.khuruj),
      (Strings.ridf, qafiya.ridf),
      (Strings.tasis, qafiya.tasis),
      (Strings.dakhil, qafiya.dakhil),
    ];
    final alternative = qafiya.alternativeRawi;
    return QafiyaView(
      text: qafiya.text,
      label: qafiya.label,
      type: qafiya.type?.label,
      binding: qafiya.isMutlaqa ? Strings.mutlaqa : Strings.muqayyada,
      letters: [
        for (final (role, letter) in roles)
          if (letter != null) QafiyaLetterView(role, show(letter)),
      ],
      alternativeRawi: alternative == null ? null : show(alternative),
    );
  }

  // --------------------------------------------------------------- notes ---

  static String _otherReading(String half) =>
      'قُرئ $half على وجهٍ يستقيم به الوزن: بإشباع ميم الجمع، أو بقصر هاء '
      'الضمير، أو بحذف ألف «أنا».';

  /// What the arudi writing had to choose in [word], in plain words.
  static String writingNote(
    engine.AmbiguityRule rule,
    String word,
  ) => switch (rule) {
    engine.AmbiguityRule.unsupportedCharacter =>
      'الرمز «$word» ليس من حروف العربية، فأُهمل.',
    engine.AmbiguityRule.alifAsHamza =>
      'في «$word»: ألفٌ عليها حركة أو في أول الكلمة قبل متحرك، فقُرئت همزة.',
    engine.AmbiguityRule.shaddaWithoutHaraka =>
      'في «$word»: حرف مشدّد بلا حركة، فعُدّ حرفين ساكنين.',
    engine.AmbiguityRule.tanweenAtVerseEnd =>
      'في «$word»: التنوين في آخر البيت لا يُنطق نوناً، فأُشبعت الحركة قبله.',
    engine.AmbiguityRule.waslOrLongVowel =>
      'في «$word»: الألف قبل الحرف المشدّد عُدّت همزة وصل فسقطت، وقد تكون '
          'ألف مدّ.',
    engine.AmbiguityRule.sunLetterWithoutShadda =>
      'في «$word»: حرف شمسي بعد «ال» بلا شدّة؛ أُسقطت اللام وضُعّف الحرف.',
    engine.AmbiguityRule.silentAlif =>
      'في «$word»: ألف لا تُنطق في موضعها، فأُسقطت.',
    engine.AmbiguityRule.haDamir =>
      'في «$word»: الهاء الأخيرة قد تكون ضميراً وقد تكون من أصل الكلمة؛ '
          'عُدّت ضميراً.',
    engine.AmbiguityRule.sakinsMeeting =>
      'بعد «$word»: التقى ساكنان، فحُرّك آخر الكلمة.',
    engine.AmbiguityRule.sakinsInsideWord =>
      'في «$word»: ساكنان متتاليان، أُبقيا كما كُتبا.',
    engine.AmbiguityRule.missingHaraka =>
      'في «$word»: حرف بلا حركة، فعُدّ ساكناً.',
  };

  /// What the reading of the قافية had to choose in [word], in plain words.
  static String qafiyaNote(engine.QafiyaNoteKind kind, String word) =>
      switch (kind) {
        engine.QafiyaNoteKind.suffixVowel =>
          'في «$word»: حرف المدّ الأخير ضمير، فجُعل الرويّ الحرفَ الذي قبله، '
              'ويجوز أن يكون المدّ هو الرويّ.',
        engine.QafiyaNoteKind.finalVowel =>
          'في «$word»: حرف المدّ الأخير من أصل الكلمة؛ جُعل الرويّ الحرفَ الذي '
              'قبله، ويجوز أن يكون المدّ هو الرويّ.',
        engine.QafiyaNoteKind.haMayBeRoot =>
          'في «$word»: الهاء الأخيرة عُدّت ضميراً فهي وصل، وقد تكون من أصل '
              'الكلمة فتكون هي الرويّ.',
        engine.QafiyaNoteKind.tasisAcrossWords =>
          'ألف التأسيس في «$word» والرويّ في كلمة أخرى؛ ولا يُعتدّ بها إلا إذا '
              'كان الرويّ في ضمير.',
        engine.QafiyaNoteKind.tanweenAtEnd =>
          'في «$word»: آخر الشطر منوَّن، ونون التنوين لا تكون رويّاً.',
        engine.QafiyaNoteKind.tooLong =>
          'بين ساكنَي القافية أكثر من أربعة متحركات، فلا نوع لها.',
      };
}
