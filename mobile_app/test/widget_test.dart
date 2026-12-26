import 'package:flutter_test/flutter_test.dart';
import 'package:helper_mobile/main.dart';

void main() {
  testWidgets('HelperMonitorApp boots without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const HelperMonitorApp());
    await tester.pump();
    expect(find.byType(HelperMonitorApp), findsOneWidget);
  });
}
