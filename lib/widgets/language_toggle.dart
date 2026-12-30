import 'package:flutter/material.dart';

import '../services/language_service.dart';

/// EN | አማርኛ switch. Language names are shown in their own script and are
/// never translated, so an Amharic speaker can always find their language.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final languageService = LanguageService();
    return ListenableBuilder(
      listenable: languageService,
      builder: (context, _) {
        return SegmentedButton<Locale>(
          segments: const [
            ButtonSegment<Locale>(
              value: LanguageService.english,
              label: Text('EN'),
            ),
            ButtonSegment<Locale>(
              value: LanguageService.amharic,
              label: Text('አማርኛ'),
            ),
          ],
          selected: {languageService.locale},
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onSelectionChanged: (selection) {
            languageService.setLocale(selection.first);
          },
        );
      },
    );
  }
}
