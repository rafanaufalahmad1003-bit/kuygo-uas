import 'package:flutter_test/flutter_test.dart';
import 'package:kuygo_passenger/main.dart';

void main() {
  testWidgets('KuyGoApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KuyGoApp());
    expect(find.byType(KuyGoApp), findsOneWidget);
    // Settle splash timer
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });
}
