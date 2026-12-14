/// The places of the app, and how to write the address of each.
abstract final class AppRoutes {
  static const String analyzer = '/';
  static const String resultPath = '/result';
  static const String meters = '/meters';
  static const String library = '/library';
  static const String librarySearchSegment = 'search';
  static const String librarySearch = '$library/$librarySearchSegment';
  static const String sourcesSegment = 'sources';
  static const String settings = '/settings';
  static const String privacySegment = 'privacy';
  static const String privacy = '$settings/$privacySegment';

  static const String sadrParameter = 'sadr';
  static const String ajuzParameter = 'ajuz';
  static const String preferredMeterParameter = 'meter';
  static const String modeParameter = 'mode';

  /// The [modeParameter] of one half weighed on its own.
  static const String halfMode = 'half';
  static const String meterParameter = 'number';
  static const String packParameter = 'pack';
  static const String poemParameter = 'poem';
  static const String verseParameter = 'verse';

  /// The result of analyzing a verse; in [meter], if it scans in it, when
  /// the user adopted a reading of that meter. With [half], [sadr] is one
  /// half weighed on its own and [ajuz] is empty.
  static String result(
    String sadr,
    String ajuz, {
    String? meter,
    bool half = false,
  }) => Uri(
    path: resultPath,
    queryParameters: {
      sadrParameter: sadr,
      ajuzParameter: ajuz,
      preferredMeterParameter: ?meter,
      modeParameter: ?(half ? halfMode : null),
    },
  ).toString();

  /// The page of the meter with the traditional [number].
  static String meter(int number) => '$meters/$number';

  /// The sources and licences of the library's texts.
  static const String sources = '$settings/$sourcesSegment';

  /// The diwan of the pack [pack].
  static String diwan(String pack) => '$library/diwan/$pack';

  /// The poem [poem] of the diwan [pack], at the verse [verse] if given.
  static String poem(String pack, int poem, {int? verse}) => Uri(
    path: '${diwan(pack)}/poem/$poem',
    queryParameters: {verseParameter: ?verse?.toString()},
  ).toString();
}
