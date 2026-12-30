import 'package:flutter/widgets.dart';

import '../services/language_service.dart';
import 'app_localizations.dart';

/// Short access to translations: `context.l10n.navHome`.
extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Context-free access for code paths where a [BuildContext] lookup is not
/// safe (e.g. inside `initState`). Resolves from the persisted app locale.
AppLocalizations get l10nStatic =>
    lookupAppLocalizations(LanguageService().locale);
