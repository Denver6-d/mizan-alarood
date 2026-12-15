/// Arabic prosody (arud) engine.
///
/// Stage 1, [AroodiWriter], turns a fully diacritized verse into its arudi
/// writing and the string of moving ("/") and sakin ("0") symbols.
///
/// Stage 2, [analyzeVerse], matches that writing against the sixteen meters
/// and, when the verse fits none, says where it breaks.
///
/// Stage 3, [analyzeQafiya], reads the قافية of the verse and its letters; its
/// result is part of what [analyzeVerse] returns.
///
/// [analyzeHalf] weighs one half on its own: the line of a مشطور or a
/// منهوك, or a sadr or an ajuz before the other half is written.
///
/// Beside the stages, [missingTashkeelWords] names the words of a half that
/// were typed without their harakat.
///
/// [GuidedDiacritizer] goes the other way: given the probabilities a
/// diacritizer gives the marks of each letter of a verse typed without them,
/// it finds the most probable readings that scan, ranked, with how sure the
/// answer is.
library;

export 'src/analysis.dart'
    show MeterCandidate, VerseAnalysis, analyzeVerse, maxReadingsTried;
export 'src/aroodi_writer.dart' show AroodiWriter;
export 'src/half_analysis.dart' show HalfAnalysis, HalfCandidate, analyzeHalf;
export 'src/guided/guided_diacritizer.dart'
    show
        GuidedConfidence,
        GuidedDiacritizer,
        GuidedMeter,
        GuidedResult,
        GuidedSettings,
        MarkRepair,
        MarkRepairer,
        RepairSettings;
export 'src/guided/tashkeel_class.dart';
export 'src/meter_matcher.dart'
    show
        HalfBreak,
        HalfMatch,
        HalfRole,
        MeterBreak,
        MeterMatch,
        Mismatch,
        MismatchKind,
        ScannedFoot,
        locateHalfBreak,
        matchHalf,
        matchSymbols,
        patternCount;
export 'src/meters/change.dart';
export 'src/meters/foot.dart';
export 'src/meters/frequency.dart';
export 'src/meters/meter.dart';
export 'src/meters/meter_patterns.dart';
export 'src/meters/meters.dart' show meters;
export 'src/missing_tashkeel.dart' show missingTashkeelWords;
export 'src/model.dart';
export 'src/meters/pattern_index.dart' show PatternRole;
export 'src/normalizer.dart' show foldLetterForms, normalizeArabic;
export 'src/sample_verses.dart';
export 'src/qafiya.dart'
    show
        Qafiya,
        QafiyaLetter,
        QafiyaNote,
        QafiyaNoteKind,
        QafiyaType,
        analyzeQafiya,
        qafiyaTypeOfSymbols,
        rawiNames;
