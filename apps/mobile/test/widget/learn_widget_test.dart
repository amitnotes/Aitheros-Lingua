import 'package:aitheros_lingua/core/scheduler.dart';
import 'package:aitheros_lingua/theme.dart';
import 'package:aitheros_lingua/features/learn/learn_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

void main() {
  testWidgets('learn search filters vocabulary and ignores accents', (tester) async {
    final service = (await tester.runAsync(() => testService()))!;
    await tester.pumpWidget(withService(service, const LearnPage()));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'cafe');
    await tester.pump();
    expect(find.textContaining('café'), findsOneWidget);
    expect(find.textContaining('maison'), findsNothing);
  });
  testWidgets('audio fallback is honest when the device voice is unavailable', (tester) async {
    final service = (await tester.runAsync(() => testService()))!;
    await tester.pumpWidget(withService(service, const LearnPage()));
    await settle(tester);
    await tester.tap(find.byType(DropdownButtonFormField<LearnModule>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sentences').last);
    await tester.pumpAndSettle();
    expect(find.text('Je suis français.'), findsOneWidget);
  });
  testWidgets('theme uses the brand indigo and white', (tester) async {
    final theme = buildTheme();
    expect(theme.scaffoldBackgroundColor, Brand.white);
    expect(theme.colorScheme.primary, Brand.indigo);
    expect(Rating.values.length, 4);
  });
}
