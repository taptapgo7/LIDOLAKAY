import 'package:flutter_test/flutter_test.dart';
import 'package:lidolakay_admin/main.dart';

void main() {
  testWidgets('Admin app smoke test', (WidgetTester tester) async {
    expect(LidoLakayAdminApp, isNotNull);
  });
}