import 'package:collectigo/data/trade_repository.dart';
import 'package:collectigo/marketplace_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('marketplace can submit a trade request', (tester) async {
    await tester.pumpWidget(MyApp(repository: DemoTradeRepository()));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('Skybound Dragon'), findsOneWidget);
    await tester.tap(find.text('Skybound Dragon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Propose a trade'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'Moonlit Mage');
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    expect(find.text('MY REQUESTS'), findsOneWidget);
    expect(find.text('Skybound Dragon'), findsNWidgets(2));
    expect(find.text('Moonlit Mage'), findsOneWidget);
  });

  testWidgets('inbox can accept an incoming request', (tester) async {
    await tester.pumpWidget(MyApp(repository: DemoTradeRepository()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inbox').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Accept offer'));
    await tester.pumpAndSettle();

    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Mark trade complete'), findsOneWidget);
    await tester.tap(find.text('Mark trade complete'));
    await tester.pumpAndSettle();

    expect(find.text('Complete'), findsOneWidget);
  });

  testWidgets('inventory can add a card', (tester) async {
    await tester.pumpWidget(MyApp(repository: DemoTradeRepository()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inventory').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add card'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Frostwing Scout');
    await tester.enterText(fields.at(1), 'Winter Circuit');
    await tester.enterText(fields.at(2), '7.50');
    await tester.tap(find.text('Save card'));
    await tester.pumpAndSettle();

    expect(find.text('Frostwing Scout'), findsOneWidget);
    await tester.tap(find.text('Explore').last);
    await tester.pumpAndSettle();
    expect(find.text('Frostwing Scout'), findsOneWidget);
  });
}
