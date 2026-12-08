import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mizan_alarood/main.dart';

void main() {
  testWidgets('home screen is Arabic and right-to-left', (tester) async {
    await tester.pumpWidget(const MizanAlaroodApp());
    await tester.pumpAndSettle();

    expect(find.text(MizanAlaroodApp.appTitle), findsOneWidget);

    final BuildContext context = tester.element(find.byType(HomeScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Localizations.localeOf(context), const Locale('ar'));
  });
}
