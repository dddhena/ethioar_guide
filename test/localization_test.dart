import 'package:ethioar_guide/l10n/app_localizations.dart';
import 'package:ethioar_guide/l10n/l10n_context.dart';
import 'package:ethioar_guide/services/language_service.dart';
import 'package:ethioar_guide/widgets/language_toggle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _testApp() {
  final languageService = LanguageService();
  return ListenableBuilder(
    listenable: languageService,
    builder: (context, _) {
      return MaterialApp(
        locale: languageService.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                Text(context.l10n.navHome),
                Text(context.l10n.languageChoose),
                const LanguageToggle(),
              ],
            ),
          ),
        ),
      );
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    LanguageService().resetForTesting();
    await LanguageService().initialize();
  });

  testWidgets('shows English by default, Amharic after tapping toggle',
      (tester) async {
    await tester.pumpWidget(_testApp());
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Choose language'), findsOneWidget);

    await tester.tap(find.text('አማርኛ'));
    await tester.pumpAndSettle();

    expect(find.text('መነሻ'), findsOneWidget);
    expect(find.text('ቋንቋ ይምረጡ'), findsOneWidget);
    expect(LanguageService().isAmharic, isTrue);
  });

  testWidgets('welcomeBack placeholder works in both languages',
      (tester) async {
    late AppLocalizations en;
    late AppLocalizations am;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) {
            en = context.l10n;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('am'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) {
            am = context.l10n;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(en.welcomeBack('Henok'), 'Welcome back, Henok!');
    expect(am.welcomeBack('Henok'), 'እንኳን ደህና መጡ፣ Henok!');
  });
}
