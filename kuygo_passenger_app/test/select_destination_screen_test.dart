import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuygo_passenger/select_destination_screen.dart';

void main() {
  testWidgets('confirmOnSelect langsung mengembalikan lokasi terpilih',
      (WidgetTester tester) async {
    Map<String, dynamic>? result;

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () async {
              result = await Navigator.push<Map<String, dynamic>>(
                context,
                MaterialPageRoute(
                  builder: (_) => const SelectDestinationScreen(
                    confirmOnSelect: true,
                  ),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Universitas Malikussaleh'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!['title'], 'Universitas Malikussaleh');
    expect(find.byType(SelectDestinationScreen), findsNothing);
  });
}
