import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/app_theme.dart';

/// The background under the system navigation bar, for a screen with no
/// bottom bar of its own.
///
/// Put it in the `bottomNavigationBar` of the [Scaffold]: it is exactly as
/// high as the inset the system keeps at the bottom of the screen, so the
/// body ends above it and nothing scrolls behind the system buttons. Where
/// there is no inset it takes no room.
class SystemInsetStrip extends StatelessWidget {
  const SystemInsetStrip({super.key});

  static const Key stripKey = Key('system-inset-strip');

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: stripKey,
      width: double.infinity,
      height: MediaQuery.paddingOf(context).bottom,
      child: ColoredBox(color: context.palette.bg),
    );
  }
}

/// Opens the licenses of the app, with the strip under them like every
/// screen of the app.
Future<void> showAppLicenses(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (context) => const Scaffold(
          body: LicensePage(
            applicationName: Strings.appName,
            applicationVersion: Strings.appVersion,
          ),
          bottomNavigationBar: SystemInsetStrip(),
        ),
      ),
    );
