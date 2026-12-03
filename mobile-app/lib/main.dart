import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'services/api.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'state/session.dart';
import 'widgets/common_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final session = SessionController(FitTrackApi())..restore();
  runApp(FitTrackApp(session: session));
}

class FitTrackApp extends StatelessWidget {
  const FitTrackApp({super.key, required this.session});

  final SessionController session;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF257450)),
      scaffoldBackgroundColor: const Color(0xFFF6F9F5),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        filled: true,
        fillColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF6F9F5)),
    );
    return ListenableBuilder(
      listenable: session,
      builder: (context, child) => MaterialApp(
        key: ValueKey(session.stage),
        title: 'FitTrack',
        debugShowCheckedModeBanner: false,
        theme: theme,
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: switch (session.stage) {
          SessionStage.loading => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          SessionStage.signedOut => AuthScreen(session: session),
          SessionStage.signedIn => HomeScreen(session: session),
          SessionStage.unavailable => Scaffold(
            appBar: AppBar(title: const Text('FitTrack')),
            body: RetryView(message: session.error!, onRetry: session.restore),
          ),
        },
      ),
    );
  }
}
