import 'package:flutter_test/flutter_test.dart';
import 'package:multimodal_translator/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const MultiModalTranslatorApp());
    expect(find.text('Text'), findsWidgets);
  });
}
