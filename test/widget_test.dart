import 'package:flutter_test/flutter_test.dart';
import 'package:world_cup_2026_simulator/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const WorldCupApp());
    expect(find.text('محاكي كأس العالم 2026'), findsOneWidget);
  });
}
