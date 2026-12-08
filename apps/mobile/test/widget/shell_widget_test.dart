import 'package:aitheros_lingua/features/home/home_page.dart';
import 'package:aitheros_lingua/features/shell/home_shell.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

void main() {
  testWidgets('shell shows five tabs and a visible DEMO banner', (tester) async {
    final service = (await tester.runAsync(() => testService()))!;
    await tester.pumpWidget(withService(service, const HomeShell()));
    await settle(tester);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Learn'), findsWidgets);
    expect(find.text('Practice'), findsWidgets);
    expect(find.text('Speak'), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
    expect(find.textContaining('DEMO · offline sample pack'), findsOneWidget);
  });
  testWidgets('home shows due count and word of the day', (tester) async {
    final service = (await tester.runAsync(() => testService()))!;
    await tester.pumpWidget(withService(service, const HomePage()));
    await settle(tester);
    expect(find.text('Word of the day'), findsOneWidget);
    expect(find.textContaining('Due today: 0'), findsOneWidget);
    expect(find.textContaining('Streak: 0'), findsOneWidget);
  });
}
