/// The one place where engine results become what the result screen shows.
library;

import 'package:arood_engine/arood_engine.dart' as engine;

import '../../../core/prosody_words.dart';
import '../../../core/strings.dart';
import '../verse_text.dart';
import 'foot_alignment.dart';
import 'result_models.dart';

/// Analyzes a verse and maps the result. This is what runs off the UI
/// thread.
///
/// With [meter], the verse is shown in that meter if it scans in it, though
/// the engine may rank another first: the meter of a reading the user
/// adopted. With [half], [sadr] is one half weighed on its own.
AnalysisView analyzeToView(
  String sadr,
  String ajuz, [
  String? meter,
  bool half = false,
]) => half
    ? ResultMapper.mapHalf(sadr, engine.analyzeHalf(sadr), meter: meter)
    : ResultMapper.map(
        sadr,
        ajuz,
        engine.analyzeVerse(sadr, ajuz),
        meter: meter,
      );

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
    engine.VerseAnalysis analysis, {
    String? meter,
  }) {
    // The first candidate of the meter asked for, if there is one.
    final preferred = meter == null
        ? null
        : analysis.candidates.where((c) => c.meter.name == meter).firstOrNull;
    final best = preferred ?? analysis.best;
    final report = analysis.breakReport;
    final hasAjuz = analysis.ajuz.units.isNotEmpty;

    // The words typed without their tashkeel, by half.
    final sadrMissing = engine.missingTashkeelWords(sadr);
    final ajuzMissing = engine.missingTashkeelWords(ajuz);

    final halves = <HalfView>[];
    BreakView? breakInfo;
    if (best != null) {
      halves.add(
        _fittingHalf(
          Strings.sadr,
          analysis.sadr,
          best.sadrReading,
          best.sadrFeet,
          sadrMissing,
        ),
      );
      final ajuzReading = best.ajuzReading;
      if (ajuzReading != null) {
        halves.add(
          _fittingHalf(
            Strings.ajuz,
            analysis.ajuz,
            ajuzReading,
            best.ajuzFeet,
            ajuzMissing,
          ),
        );
      }
    } else if (report != null) {
      final mismatches = <MismatchView>[];
      void add(
        String title,
        engine.HalfResult half,
        engine.HalfBreak broken,
        List<int> missing,
      ) {
        final view = _brokenHalf(title, half, broken, missing);
        final mismatch = _mismatch(halves.length, view, half, broken);
        halves.add(view);
        if (mismatch != null) mismatches.add(mismatch);
      }

      add(Strings.sadr, analysis.sadr, report.sadr, sadrMissing);
      final ajuzBreak = report.ajuz;
      if (ajuzBreak != null) {
        add(Strings.ajuz, analysis.ajuz, ajuzBreak, ajuzMissing);
      }
      breakInfo = BreakView(
        meter: report.meter.name,
        form: report.form.name,
        halfCount: halves.length,
        mismatches: mismatches,
        isFar: report.isFar,
      );
    } else {
      // Nothing to scan: show the words as they are.
      halves.add(_plainHalf(Strings.sadr, analysis.sadr, sadrMissing));
      if (hasAjuz) {
        halves.add(_plainHalf(Strings.ajuz, analysis.ajuz, ajuzMissing));
      }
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
    );
  }

  /// One half weighed on its own: the line of a مشطور or a منهوك, or a
  /// half of a meter of two. One row of scansion, titled الشطر; a قافية
  /// only for a line, every line of which rhymes.
  static AnalysisView mapHalf(
    String text,
    engine.HalfAnalysis analysis, {
    String? meter,
  }) {
    final preferred = meter == null
        ? null
        : analysis.candidates.where((c) => c.meter.name == meter).firstOrNull;
    final best = preferred ?? analysis.best;
    final report = analysis.breakReport;
    final missing = engine.missingTashkeelWords(text);

    final HalfView half;
    BreakView? breakInfo;
    if (best != null) {
      half = _fittingHalf(
        Strings.half,
        analysis.writingOf(best),
        best.reading,
        best.feet,
        missing,
      );
    } else if (report != null) {
      final writing = report.role == engine.HalfRole.sadr
          ? analysis.writing
          : analysis.rhymeWriting;
      half = _brokenHalf(Strings.half, writing, report.sadr, missing);
      final mismatch = _mismatch(0, half, writing, report.sadr);
      breakInfo = BreakView(
        meter: report.meter.name,
        form: report.form.name,
        halfCount: 1,
        mismatches: [?mismatch],
        isFar: report.isFar,
        tied: [for (final meter in report.tied) meter.name],
      );
    } else {
      half = _plainHalf(Strings.half, analysis.writing, missing);
    }

    final writing = best == null ? analysis.writing : analysis.writingOf(best);
    return AnalysisView(
      sadr: text,
      ajuz: '',
      isHalf: true,
      fit: best == null ? null : _halfFit(best, analysis),
      breakInfo: breakInfo,
      halves: [half],
      // Only a line has a قافية of its own.
      qafiya: best != null && best.isLine ? _qafiya(analysis.qafiya) : null,
      notes: [
        if (best != null && best.readingIndex != 0) _otherReading(Strings.half),
        for (final note in writing.ambiguities)
          writingNote(note.rule, note.word),
        if (best != null && best.isLine)
          for (final note in analysis.qafiya?.ambiguities ?? const [])
            qafiyaNote(note.kind, note.word),
      ],
    );
  }

  static FitView _halfFit(
    engine.HalfCandidate best,
    engine.HalfAnalysis analysis,
  ) {
    String title(engine.HalfCandidate c) => '${c.meter.name} ${c.form.name}';
    final others = <String>[];
    final halfOf = <String>[];
    for (final candidate in analysis.candidates) {
      if (identical(candidate, best)) continue;
      final name = title(candidate);
      if (name == title(best)) continue;
      // A line: the meters of two halves it can be a half of, apart.
      final list = best.isLine && !candidate.isLine ? halfOf : others;
      if (!list.contains(name)) list.add(name);
    }
    final FitRole role;
    if (best.isLine) {
      role = FitRole.line;
    } else {
      final roles = analysis.rolesIn(best.meter);
      role = roles.length > 1
          ? FitRole.either
          : (roles.single == engine.HalfRole.sadr
                ? FitRole.sadr
                : FitRole.ajuz);
    }
    final last = best.feet.last;
    return FitView(
      meter: best.meter.name,
      form: best.form.name,
      arud: _lastFoot(last),
      arudState: null,
      darb: _lastFoot(last),
      darbState: footState(last.variant.changes, feminine: false),
      isMusarra: false,
      alternatives: others,
      role: role,
      halfOf: halfOf,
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
      // A single line has no عروض apart from its ضرب.
      arudState: best.ajuzReading == null
          ? null
          : footState(best.arud.variant.changes, feminine: true),
      darb: _lastFoot(best.darb),
      darbState: footState(best.darb.variant.changes, feminine: false),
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
    List<int> missing,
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
    missingWords: missing,
  );

  static HalfView _brokenHalf(
    String title,
    engine.HalfResult half,
    engine.HalfBreak broken,
    List<int> missing,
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
      missingWords: missing,
    );
  }

  static HalfView _plainHalf(
    String title,
    engine.HalfResult half,
    List<int> missing,
  ) => HalfView(
    title: title,
    words: half.words,
    feet: const [],
    arudiText: half.aroodiText,
    symbols: half.symbols,
    brokenWords: const {},
    missingWords: missing,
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
    int halfIndex,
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
    final index = mismatch.sourceWordIndex;
    final word = index >= 0 && index < half.words.length
        ? half.words[index]
        : '';
    return MismatchView(
      halfIndex: halfIndex,
      halfTitle: view.title,
      word: word,
      kind: mismatch.kind.label,
      plain: breakSentence(mismatch.kind, word),
      footName: foot.name,
      expectedSymbols: foot.expectedSymbols,
      actualSymbols: foot.symbols,
    );
  }

  // -------------------------------------------------------------- qafiya ---

  static QafiyaView? _qafiya(engine.Qafiya? qafiya) {
    if (qafiya == null) return null;
    String name(engine.QafiyaLetter letter) => letterName(letter.letter);
    String voweled(engine.QafiyaLetter letter) =>
        letterWithVowel(letter.letter, letter.haraka);

    final rawi = qafiya.rawi;
    final alternative = qafiya.alternativeRawi;
    final type = qafiya.type;
    final tasis = qafiya.tasis;
    final dakhil = qafiya.dakhil;
    final ridf = qafiya.ridf;
    final wasl = qafiya.wasl;
    final khuruj = qafiya.khuruj;
    // لامية مكسورة: the name the poem takes from its rawi comes first.
    final poemName = qafiya.label.split(' ').first;
    return QafiyaView(
      text: qafiya.text,
      rows: [
        QafiyaRowView(Strings.qafiya, qafiya.text, isVerse: true),
        QafiyaRowView(
          Strings.rawi,
          rawi.letter == 'ا'
              ? '${name(rawi)}${Strings.dot}${Strings.maqsura}'
              : '${voweled(rawi)}${Strings.dot}$poemName',
          note: alternative == null
              ? null
              : '${Strings.or}: ${name(alternative)}',
        ),
        QafiyaRowView(
          Strings.qafiyaType,
          [
            // متدارك names the kind; with القافية it is متداركة.
            if (type != null) '${type.label}ة',
            qafiya.isMutlaqa ? Strings.mutlaqa : Strings.muqayyada,
          ].join(Strings.dot),
        ),
        if (tasis != null)
          QafiyaRowView(
            Strings.tasisAndDakhil,
            [name(tasis), if (dakhil != null) name(dakhil)].join(Strings.dot),
          ),
        if (ridf != null) QafiyaRowView(Strings.ridf, name(ridf)),
        if (wasl != null)
          QafiyaRowView(
            Strings.wasl,
            wasl.isMoving ? voweled(wasl) : name(wasl),
          ),
        if (khuruj != null) QafiyaRowView(Strings.khuruj, name(khuruj)),
      ],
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
