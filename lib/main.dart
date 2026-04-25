import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/translation_provider.dart';
import 'providers/history_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/connectivity_provider.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppTheme.primaryDeep,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize providers that need async setup
  final settingsProvider = SettingsProvider();
  await settingsProvider.initialize();

  final connectivityProvider = ConnectivityProvider();
  await connectivityProvider.initialize();

  runApp(MultiModalTranslatorApp(
    settingsProvider: settingsProvider,
    connectivityProvider: connectivityProvider,
  ));
}

class MultiModalTranslatorApp extends StatefulWidget {
  final SettingsProvider settingsProvider;
  final ConnectivityProvider connectivityProvider;

  const MultiModalTranslatorApp({
    super.key,
    required this.settingsProvider,
    required this.connectivityProvider,
  });

  @override
  State<MultiModalTranslatorApp> createState() =>
      _MultiModalTranslatorAppState();
}

class _MultiModalTranslatorAppState extends State<MultiModalTranslatorApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Providers can react to lifecycle via this observer
    super.didChangeAppLifecycleState(state);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TranslationProvider()),
        ChangeNotifierProvider(create: (_) => HistoryProvider()),
        ChangeNotifierProvider.value(value: widget.settingsProvider),
        ChangeNotifierProvider.value(value: widget.connectivityProvider),
      ],
      child: MaterialApp(
        title: 'MultiModel X',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const SplashScreen(),
        builder: (context, child) {
          return child ?? const SizedBox.shrink();
        },
      ),
    );
  }
}
