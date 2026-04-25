import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:multimodal_translator/providers/translation_provider.dart';
import 'package:multimodal_translator/providers/history_provider.dart';
import 'package:multimodal_translator/providers/settings_provider.dart';
import 'package:multimodal_translator/providers/connectivity_provider.dart';
import 'package:multimodal_translator/screens/home_screen.dart';
import 'package:multimodal_translator/theme/app_theme.dart';

void main() {
  testWidgets('App launches successfully to HomeScreen', (WidgetTester tester) async {
    final settings = SettingsProvider();
    final connectivity = ConnectivityProvider();
    
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => TranslationProvider()),
          ChangeNotifierProvider(create: (_) => HistoryProvider()),
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: connectivity),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const HomeScreen(),
        ),
      ),
    );
    
    // Pump once to let initial frame render. Do not use pumpAndSettle because of infinite animations.
    await tester.pump();
    
    expect(find.text('Text'), findsWidgets);
    expect(find.byIcon(Icons.image_rounded), findsWidgets);
    expect(find.byIcon(Icons.mic_rounded), findsWidgets);
  });
}
