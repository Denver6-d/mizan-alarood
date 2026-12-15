// The launcher icon and the splash of Android: that the resources are
// those the drawing gives (tool/identity/drawing.dart, written by
// tool/identity/identity_test.dart), and that they are all there.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../tool/identity/drawing.dart';

const _res = 'android/app/src/main/res';

const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

/// The width and the height of a PNG, from its header.
(int, int) _sizeOf(String path) {
  final header = ByteData.sublistView(File(path).readAsBytesSync(), 16, 24);
  return (header.getUint32(0), header.getUint32(4));
}

String _read(String path) =>
    File(path).readAsStringSync().replaceAll('\r\n', '\n');

void main() {
  test('the marks read //0/0 from the right, within the safe zone', () {
    final marks = [
      for (final left in barLefts) (left + barWidth / 2, '/'),
      for (final center in ringCenters) (center, '0'),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    expect([for (final mark in marks) mark.$2].join(), '//0/0');

    // The point of the marks farthest from the center of the canvas: a
    // corner of a bar (the center of its round end, and its radius) or the
    // outer edge of a ring.
    const center = canvasSide / 2;
    var reach = 0.0;
    for (final left in barLefts) {
      final dx = left + barWidth / 2 - center;
      for (final y in [barTop + barRadius, barTop + barHeight - barRadius]) {
        final distance =
            math.sqrt(dx * dx + (y - center) * (y - center)) + barRadius;
        reach = math.max(reach, distance);
      }
    }
    for (final ring in ringCenters) {
      reach = math.max(
        reach,
        (ring - center).abs() + ringRadius + ringStroke / 2,
      );
    }
    expect(reach * launcherScale, lessThanOrEqualTo(safeZone / 2));
    // On the splash, well within the circle the system shows.
    expect(reach * splashScale, lessThan(splashCircle / 2 * 0.75));
  });

  test('the vector drawables are those of the drawing', () {
    expect(
      _read('$_res/drawable/ic_launcher_foreground.xml'),
      launcherForegroundXml(),
    );
    expect(_read('$_res/drawable/splash_icon.xml'), splashIconXml());
  });

  test('the adaptive icons: paper, the marks, and the marks as the '
      'monochrome layer', () {
    for (final name in ['ic_launcher', 'ic_launcher_round']) {
      final xml = _read('$_res/mipmap-anydpi-v26/$name.xml');
      expect(
        xml,
        contains(
          '<background android:drawable="@color/ic_launcher_background"',
        ),
      );
      expect(
        xml,
        contains(
          '<foreground android:drawable="@drawable/ic_launcher_foreground"',
        ),
      );
      expect(
        xml,
        contains(
          '<monochrome android:drawable="@drawable/ic_launcher_foreground"',
        ),
      );
    }
    final manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, contains('android:icon="@mipmap/ic_launcher"'));
    expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));
  });

  test('the legacy icons and the branding image, at every density', () {
    for (final MapEntry(key: density, value: scale) in _densities.entries) {
      final side = (48 * scale).round();
      for (final name in ['ic_launcher', 'ic_launcher_round']) {
        expect(_sizeOf('$_res/mipmap-$density/$name.png'), (side, side));
      }
      for (final night in ['', '-night']) {
        // 200 x 80 dp: the most a branding image may be.
        expect(_sizeOf('$_res/drawable$night-$density/splash_branding.png'), (
          (200 * scale).round(),
          (80 * scale).round(),
        ));
      }
    }
  });

  test('the splash by day and by night, and the window before the first '
      'frame', () {
    String color(String xml, String name) =>
        RegExp('<color name="$name">(#[0-9A-Fa-f]+)</color>')
            .firstMatch(xml)!
            .group(1)!;
    final day = _read('$_res/values/colors.xml');
    final night = _read('$_res/values-night/colors.xml');
    expect(color(day, 'ic_launcher_background'), '#F7F6F2');
    expect(color(day, 'splash_background'), '#F7F6F2');
    expect(color(day, 'splash_icon_background'), '#FFFFFF');
    expect(color(day, 'splash_mark'), '#0F5132');
    expect(color(night, 'splash_background'), '#141516');
    expect(color(night, 'splash_icon_background'), '#1C1D1F');
    expect(color(night, 'splash_mark'), '#6CC497');

    for (final folder in ['values-v31', 'values-night-v31']) {
      final styles = _read('$_res/$folder/styles.xml');
      for (final item in [
        'android:windowSplashScreenBackground">@color/splash_background<',
        'android:windowSplashScreenAnimatedIcon">@drawable/splash_icon<',
        'android:windowSplashScreenIconBackgroundColor">'
            '@color/splash_icon_background<',
        'android:windowSplashScreenBrandingImage">@drawable/splash_branding<',
      ]) {
        expect(styles, contains(item), reason: folder);
      }
    }
    // Before Android 12, and under the splash after it: the same ground.
    for (final folder in ['drawable', 'drawable-v21']) {
      final launch = _read('$_res/$folder/launch_background.xml');
      expect(launch, contains('@color/splash_background'));
      expect(launch, contains('@color/splash_icon_background'));
      expect(launch, contains('@drawable/splash_icon'));
      expect(launch, isNot(contains('@android:color/white')));
    }
  });
}
