/// The mark of the app: «فعولن» in the symbols of its scansion, //0/0, read
/// from the right. One drawing, on the 108 x 108 canvas of an adaptive
/// icon, for the launcher icon, its legacy pictures and the splash.
library;

import 'dart:ui';

/// The side of the canvas of an adaptive icon layer.
const double canvasSide = 108;

/// The part of the canvas a launcher shows, before its mask: 18 to 90.
const double viewportSide = 72;

/// The left edges of the bars (the moving letters), from the right.
const List<double> barLefts = [82.5, 72.5, 41.5];
const double barTop = 41;
const double barWidth = 5;
const double barHeight = 26;
const double barRadius = 2.5;

/// The centers of the rings (the still letters), from the right.
const List<double> ringCenters = [59.5, 28.5];
const double ringCenterY = 54;
const double ringRadius = 6;
const double ringStroke = 4;

/// The safe zone of an adaptive icon: the circle, 66 dp across, that every
/// launcher shows whatever its mask.
const double safeZone = 66;

/// The marks as drawn reach 35.2 from the center of the canvas (the corners
/// of the bar on the right), past the safe zone (33) and against the edge
/// of a round mask (36). The launcher icon draws them this much smaller,
/// about the center: 32.8 at most, within the safe zone.
const double launcherScale = 0.93;

/// How much larger the marks are on the 240 dp canvas of the splash icon
/// than on the 108 dp canvas of the launcher icon: 107 dp wide, within the
/// 160 dp circle the system shows of it.
const double splashScale = 1.6;
const double splashCanvasSide = 240;
const double splashCircle = 160;

const Color paper = Color(0xFFF7F6F2);
const Color green = Color(0xFF0F5132);

/// The colors of the splash, by day and by night.
class SplashColors {
  const SplashColors({
    required this.background,
    required this.iconBackground,
    required this.mark,
    required this.title,
    required this.caption,
  });

  final Color background;
  final Color iconBackground;
  final Color mark;
  final Color title;
  final Color caption;

  static const SplashColors day = SplashColors(
    background: paper,
    iconBackground: Color(0xFFFFFFFF),
    mark: green,
    title: green,
    caption: Color(0xFF5B5F5C),
  );

  static const SplashColors night = SplashColors(
    background: Color(0xFF141516),
    iconBackground: Color(0xFF1C1D1F),
    mark: Color(0xFF6CC497),
    title: Color(0xFF6CC497),
    caption: Color(0xFFA6A9AD),
  );
}

/// Paints the marks in [color] on a canvas of [canvasSide], at [scale]
/// about its center.
void paintMarks(Canvas canvas, Color color, {double scale = 1}) {
  canvas
    ..save()
    ..translate(canvasSide / 2, canvasSide / 2)
    ..scale(scale)
    ..translate(-canvasSide / 2, -canvasSide / 2);
  final fill = Paint()
    ..color = color
    ..isAntiAlias = true;
  for (final left in barLefts) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, barTop, barWidth, barHeight),
        const Radius.circular(barRadius),
      ),
      fill,
    );
  }
  final stroke = Paint()
    ..color = color
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeWidth = ringStroke;
  for (final center in ringCenters) {
    canvas.drawCircle(Offset(center, ringCenterY), ringRadius, stroke);
  }
  canvas.restore();
}

String _n(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

/// The paths of the marks, as the elements of a vector drawable; [color]
/// is a color or a reference to one.
String _markPaths(String color, String indent) {
  final out = StringBuffer();
  for (final left in barLefts) {
    final straight = _n(barHeight - 2 * barRadius);
    out
      ..writeln('$indent<path')
      ..writeln('$indent    android:fillColor="$color"')
      ..writeln(
        '$indent    android:pathData="M${_n(left)},${_n(barTop + barRadius)}'
        'a${_n(barRadius)},${_n(barRadius)} 0 0 1 ${_n(barWidth)},0'
        'v${straight}a${_n(barRadius)},${_n(barRadius)} 0 0 1 '
        '-${_n(barWidth)},0z" />',
      );
  }
  for (final center in ringCenters) {
    final r = _n(ringRadius);
    final d = _n(2 * ringRadius);
    out
      ..writeln('$indent<path')
      ..writeln('$indent    android:strokeColor="$color"')
      ..writeln('$indent    android:strokeWidth="${_n(ringStroke)}"')
      ..writeln(
        '$indent    android:pathData="M${_n(center - ringRadius)},'
        '${_n(ringCenterY)}a$r,$r 0 1 0 $d,0a$r,$r 0 1 0 -$d,0z" />',
      );
  }
  return out.toString();
}

const String _generated =
    '<!-- Written by tool/identity/identity_test.dart: change the drawing\n'
    '     there (tool/identity/drawing.dart), not here. -->';

/// res/drawable/ic_launcher_foreground.xml: the foreground of the adaptive
/// icon, and its monochrome layer.
String launcherForegroundXml() =>
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '$_generated\n'
    '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
    '    android:width="${_n(canvasSide)}dp"\n'
    '    android:height="${_n(canvasSide)}dp"\n'
    '    android:viewportWidth="${_n(canvasSide)}"\n'
    '    android:viewportHeight="${_n(canvasSide)}">\n'
    '    <group\n'
    '        android:pivotX="${_n(canvasSide / 2)}"\n'
    '        android:pivotY="${_n(canvasSide / 2)}"\n'
    '        android:scaleX="$launcherScale"\n'
    '        android:scaleY="$launcherScale">\n'
    '${_markPaths('#FF0F5132', '        ')}'
    '    </group>\n'
    '</vector>\n';

/// res/drawable/splash_icon.xml: the marks on the canvas of the splash
/// icon, in the color of the day or the night.
String splashIconXml() {
  final shift = _n((splashCanvasSide - canvasSide) / 2);
  return '<?xml version="1.0" encoding="utf-8"?>\n'
      '$_generated\n'
      '<vector xmlns:android="http://schemas.android.com/apk/res/android"\n'
      '    android:width="${_n(splashCanvasSide)}dp"\n'
      '    android:height="${_n(splashCanvasSide)}dp"\n'
      '    android:viewportWidth="${_n(splashCanvasSide)}"\n'
      '    android:viewportHeight="${_n(splashCanvasSide)}">\n'
      '    <group\n'
      '        android:pivotX="${_n(canvasSide / 2)}"\n'
      '        android:pivotY="${_n(canvasSide / 2)}"\n'
      '        android:scaleX="$splashScale"\n'
      '        android:scaleY="$splashScale"\n'
      '        android:translateX="$shift"\n'
      '        android:translateY="$shift">\n'
      '${_markPaths('@color/splash_mark', '        ')}'
      '    </group>\n'
      '</vector>\n';
}
