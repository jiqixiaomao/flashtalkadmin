import 'package:flutter_test/flutter_test.dart';

import 'package:flashadmin/main.dart';

void main() {
  testWidgets('shows login screen', (tester) async {
    await tester.pumpWidget(const FlashAdminApp());

    expect(find.text('FlashAdmin'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });
}
