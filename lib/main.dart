import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/browser_screen.dart';
import 'services/storage_service.dart';
import 'state/browser_state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = BrowserState(storage: SharedPrefsBrowserStorage());
  await state.load();
  runApp(SimbaApp(state: state));
}

/// SIMBA — متصفح بحاويات على طريقة فايرفوكس.
/// واجهة عربية (RTL) بالدارجة.
class SimbaApp extends StatelessWidget {
  const SimbaApp({super.key, required this.state});

  final BrowserState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SIMBA',
      debugShowCheckedModeBanner: false,
      theme: simbaTheme(),
      locale: const Locale('ar'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: BrowserScreen(state: state),
      ),
    );
  }
}
