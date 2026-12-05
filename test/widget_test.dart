import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/main.dart';

void main() {
  testWidgets('Namaa app launches successfully', (tester) async {
    await tester.pumpWidget(const NamaaApp());

    expect(find.text('Namaa'), findsOneWidget);
  });
}