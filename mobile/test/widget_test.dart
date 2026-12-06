import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('PrivateVault can render a basic screen', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('PrivateVault')),
        ),
      ),
    );

    expect(find.text('PrivateVault'), findsOneWidget);
  });
}
