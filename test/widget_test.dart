import 'package:flutter_test/flutter_test.dart';
import 'package:sheikhathsn_store/main.dart';

void main() {
  testWidgets('Login screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(const SheikhathsnStoreApp());
    expect(find.text('SheikhathsnStore - Login'), findsOneWidget);
  });
}
