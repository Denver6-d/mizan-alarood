/// The places of the app, and how to write the address of each.
abstract final class AppRoutes {
  static const String analyzer = '/';
  static const String resultPath = '/result';
  static const String meters = '/meters';
  static const String settings = '/settings';
  static const String privacySegment = 'privacy';
  static const String privacy = '$settings/$privacySegment';

  static const String sadrParameter = 'sadr';
  static const String ajuzParameter = 'ajuz';
  static const String preferredMeterParameter = 'meter';
  static const String meterParameter = 'number';

  /// The result of analyzing a verse; in [meter], if it scans in it, when
  /// the user adopted a reading of that meter.
  static String result(String sadr, String ajuz, {String? meter}) => Uri(
    path: resultPath,
    queryParameters: {
      sadrParameter: sadr,
      ajuzParameter: ajuz,
      preferredMeterParameter: ?meter,
    },
  ).toString();

  /// The page of the meter with the traditional [number].
  static String meter(int number) => '$meters/$number';
}
