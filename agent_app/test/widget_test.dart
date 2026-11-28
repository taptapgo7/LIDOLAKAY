import 'package:flutter_test/flutter_test.dart';
import 'package:lido_lakay_agent/main.dart';

void main() {
  testWidgets('Agent app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const LidoLakayAgentApp());
    expect(find.byType(LidoLakayAgentApp), findsOneWidget);
  });
}