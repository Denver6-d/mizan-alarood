// The icon and the splash of the app, from one drawing
// (tool/identity/drawing.dart).
//
//     flutter test tool/identity/identity_test.dart
//
// writes, under android/app/src/main/res: the vector drawables of the
// launcher icon and of the splash icon, the legacy launcher icons of every
// density (minSdk is below 26), and the branding image of the splash, by
// day and by night. It writes previews as well, outside the repository: in
// the folder IDENTITY_PREVIEWS names, or ~/Projects/mizan_spike/identity.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'drawing.dart';

const _res = 'android/app/src/main/res';

/// The densities of Android, and the pixels of one dp in each.
const Map<String, double> _densities = {
  'mdpi': 1,
  'hdpi': 1.5,
  'xhdpi': 2,
  'xxhdpi': 3,
  'xxxhdpi': 4,
};

/// A legacy launcher icon is 48 dp; its shape leaves a margin, as the
/// icons of the launchers of Android 7 do.
const double _legacySide = 48;
const double _legacySquare = 42;
const double _legacySquareRadius = 9;
const double _legacyCircle = 44;

/// The branding image of the splash: 200 x 80 dp at most.
const double _brandWidth = 200;
const double _brandHeight = 80;
const String _title = 'ميزان العروض';
const String _caption = 'زِن البيت، واعرف بحره';

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final path in files) {
    loader.addFont(
      File(path).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
  }
  await loader.load();
}

Future<void> _save(
  String path,
  int width,
  int height,
  ui.Picture picture,
) async {
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path)..parent.createSync(recursive: true);
  file.writeAsBytesSync(Uint8List.sublistView(data!));
}

ui.Picture _draw(void Function(Canvas canvas) paint) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  return recorder.endRecording();
}

/// The shape of a squircle launcher, on a square of side 100.
Path _squircle() => Path()
  ..moveTo(50, 0)
  ..cubicTo(10, 0, 0, 10, 0, 50)
  ..cubicTo(0, 90, 10, 100, 50, 100)
  ..cubicTo(90, 100, 100, 90, 100, 50)
  ..cubicTo(100, 10, 90, 0, 50, 0)
  ..close();

/// Paints what a launcher shows of the adaptive icon, in a square of
/// [side] at [origin], cut to [mask] (a path on that square).
void _paintIcon(
  Canvas canvas,
  Offset origin,
  double side,
  Path mask, {
  Color background = paper,
  Color mark = green,
  double scale = launcherScale,
}) {
  canvas
    ..save()
    ..translate(origin.dx, origin.dy)
    ..clipPath(mask)
    ..drawRect(Rect.fromLTWH(0, 0, side, side), Paint()..color = background)
    ..scale(side / viewportSide)
    ..translate(
      -(canvasSide - viewportSide) / 2,
      -(canvasSide - viewportSide) / 2,
    );
  paintMarks(canvas, mark, scale: scale);
  canvas.restore();
}

Path _circle(double side) => Path()..addOval(Rect.fromLTWH(0, 0, side, side));

ui.Paragraph _line(String text, String family, double size, Color color) {
  final builder =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            fontFamily: family,
            fontSize: size,
            maxLines: 1,
          ),
        )
        ..pushStyle(
          ui.TextStyle(color: color, fontFamily: family, fontSize: size),
        )
        ..addText(text);
  return builder.build()
    ..layout(const ui.ParagraphConstraints(width: _brandWidth));
}

/// Paints the name of the app and its line under it, in a box of
/// [_brandWidth] x [_brandHeight].
void _paintBranding(Canvas canvas, SplashColors colors) {
  final title = _line(_title, 'Amiri', 30, colors.title);
  final caption = _line(_caption, 'IBMPlexSansArabic', 13, colors.caption);
  const gap = 2.0;
  final height = title.height + gap + caption.height;
  expect(height, lessThanOrEqualTo(_brandHeight), reason: 'the branding');
  expect(title.longestLine, lessThanOrEqualTo(_brandWidth));
  expect(caption.longestLine, lessThanOrEqualTo(_brandWidth));
  final top = (_brandHeight - height) / 2;
  canvas
    ..drawParagraph(title, Offset(0, top))
    ..drawParagraph(caption, Offset(0, top + title.height + gap));
}

/// Paints the splash of Android 12 on a screen of [size] dp: the icon in
/// its circle at the center, the branding at the foot.
void _paintSplash(Canvas canvas, Size size, SplashColors colors) {
  canvas.drawRect(Offset.zero & size, Paint()..color = colors.background);
  final center = size.center(Offset.zero);
  canvas.drawCircle(
    center,
    splashCircle / 2,
    Paint()
      ..color = colors.iconBackground
      ..isAntiAlias = true,
  );
  canvas
    ..save()
    ..translate(center.dx, center.dy)
    ..scale(splashScale)
    ..translate(-canvasSide / 2, -canvasSide / 2);
  paintMarks(canvas, colors.mark);
  canvas
    ..restore()
    ..save()
    // The system sets the branding 60 dp above the foot of the screen.
    ..translate(
      (size.width - _brandWidth) / 2,
      size.height - 60 - _brandHeight,
    );
  _paintBranding(canvas, colors);
  canvas.restore();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('Amiri', ['assets/fonts/amiri/Amiri-Regular.ttf']);
    await _loadFont('IBMPlexSansArabic', [
      'assets/fonts/ibm_plex_sans_arabic/IBMPlexSansArabic-Regular.ttf',
    ]);
  });

  testWidgets('the vector drawables', (tester) async {
    File('$_res/drawable/ic_launcher_foreground.xml')
        .writeAsStringSync(launcherForegroundXml());
    File('$_res/drawable/splash_icon.xml').writeAsStringSync(splashIconXml());
  });

  testWidgets('the legacy launcher icons', (tester) async {
    await tester.runAsync(() async {
      for (final MapEntry(key: density, value: scale) in _densities.entries) {
        final pixels = (_legacySide * scale).round();
        const square = (_legacySide - _legacySquare) / 2;
        const circle = (_legacySide - _legacyCircle) / 2;
        await _save(
          '$_res/mipmap-$density/ic_launcher.png',
          pixels,
          pixels,
          _draw((canvas) {
            canvas.scale(scale);
            _paintIcon(
              canvas,
              const Offset(square, square),
              _legacySquare,
              Path()..addRRect(
                RRect.fromRectAndRadius(
                  const Rect.fromLTWH(0, 0, _legacySquare, _legacySquare),
                  const Radius.circular(_legacySquareRadius),
                ),
              ),
            );
          }),
        );
        await _save(
          '$_res/mipmap-$density/ic_launcher_round.png',
          pixels,
          pixels,
          _draw((canvas) {
            canvas.scale(scale);
            _paintIcon(
              canvas,
              const Offset(circle, circle),
              _legacyCircle,
              _circle(_legacyCircle),
            );
          }),
        );
      }
    });
  });

  testWidgets('the branding image of the splash', (tester) async {
    await tester.runAsync(() async {
      for (final (night, colors) in [
        ('', SplashColors.day),
        ('-night', SplashColors.night),
      ]) {
        for (final MapEntry(key: density, value: scale) in _densities.entries) {
          await _save(
            '$_res/drawable$night-$density/splash_branding.png',
            (_brandWidth * scale).round(),
            (_brandHeight * scale).round(),
            _draw((canvas) {
              canvas.scale(scale);
              _paintBranding(canvas, colors);
            }),
          );
        }
      }
    });
  });

  testWidgets('the previews', (tester) async {
    final home =
        Platform.environment['USERPROFILE'] ?? Platform.environment['HOME']!;
    final out =
        Platform.environment['IDENTITY_PREVIEWS'] ??
        '$home/Projects/mizan_spike/identity';
    await tester.runAsync(() async {
      const side = 432.0;
      const margin = 40.0;
      const total = side + 2 * margin;
      Future<void> icon(
        String name,
        Path mask, {
        Color? background,
        Color? mark,
      }) => _save(
        '$out/$name.png',
        total.round(),
        total.round(),
        _draw((canvas) {
          _paintIcon(
            canvas,
            const Offset(margin, margin),
            side,
            mask,
            background: background ?? paper,
            mark: mark ?? green,
          );
        }),
      );

      // On a gray ground, so that the edge of the paper shows.
      Future<void> onGround(
        String name,
        Path mask, {
        double scale = launcherScale,
      }) => _save(
        '$out/$name.png',
        total.round(),
        total.round(),
        _draw((canvas) {
          canvas.drawRect(
            const Rect.fromLTWH(0, 0, total, total),
            Paint()..color = const Color(0xFFDADCD8),
          );
          _paintIcon(
            canvas,
            const Offset(margin, margin),
            side,
            mask,
            scale: scale,
          );
        }),
      );

      final squircle = _squircle().transform(
        Matrix4.diagonal3Values(side / 100, side / 100, 1).storage,
      );
      await onGround('icon_circle', _circle(side));
      await onGround('icon_squircle', squircle);
      // The marks at their size as drawn, before [launcherScale].
      await onGround('icon_circle_as_drawn', _circle(side), scale: 1);
      // The monochrome layer, as a themed icon tints it: one color for
      // the marks, one for the ground.
      await icon(
        'icon_monochrome',
        _circle(side),
        background: const Color(0xFFD7E8DC),
        mark: const Color(0xFF10251A),
      );
      // The layer itself, black on white, on its whole canvas.
      await _save(
        '$out/icon_monochrome_layer.png',
        432,
        432,
        _draw((canvas) {
          canvas
            ..drawRect(
              const Rect.fromLTWH(0, 0, 432, 432),
              Paint()..color = const Color(0xFFFFFFFF),
            )
            ..scale(432 / canvasSide);
          paintMarks(canvas, const Color(0xFF000000), scale: launcherScale);
        }),
      );
      const screen = Size(412, 915);
      for (final (name, colors) in [
        ('splash_light', SplashColors.day),
        ('splash_dark', SplashColors.night),
      ]) {
        await _save(
          '$out/$name.png',
          (screen.width * 2).round(),
          (screen.height * 2).round(),
          _draw((canvas) {
            canvas.scale(2);
            _paintSplash(canvas, screen, colors);
          }),
        );
      }
    });
  });
}
