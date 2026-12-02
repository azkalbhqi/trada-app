import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trada_app/models/models.dart';
import 'package:trada_app/screens/portal_shell.dart';
import 'package:trada_app/widgets/trada_widgets.dart';

void main() {
  test('TradingSignal computes riskRewardLabel accurately', () {
    const signal = TradingSignal(
      id: 1,
      symbol: 'BTC',
      type: 'Long',
      status: 'active',
      entryPrice: 67200,
      slPrice: 66000,
      tpPrice: 70000,
      sender: 'admin',
    );
    expect(signal.isLong, isTrue);
    expect(signal.riskRewardLabel, '2.33');
  });

  testWidgets('JustifiedBodyText renders with TextAlign.justify', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: JustifiedBodyText('Sample justified paragraph.'),
        ),
      ),
    );
    final textWidget = tester.widget<Text>(
      find.text('Sample justified paragraph.'),
    );
    expect(textWidget.textAlign, TextAlign.justify);
  });

  testWidgets('PortalShell starts on middle Info tab and shows 5 bottom nav tabs', (
    tester,
  ) async {
    const user = AuthUser(
      id: 1,
      username: 'trader',
      email: 'trader@trada.local',
      role: 'user',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: PortalShell(initialUser: user),
      ),
    );

    expect(find.text('Market Info'), findsOneWidget);
    expect(find.text('Market'), findsOneWidget);
    expect(find.text('Signals'), findsOneWidget);
    expect(find.text('Info'), findsOneWidget);
    expect(find.text('News'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
