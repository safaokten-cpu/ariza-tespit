import '../l10n/app_strings.dart';
import '../models/fault_guide.dart';
import 'packs/seed_de.dart';
import 'packs/seed_en.dart';
import 'packs/seed_es.dart';
import 'packs/seed_fr.dart';
import 'packs/seed_ru.dart';
import 'packs/seed_tr.dart';

/// Returns the 66 built-in offline fault guides for the requested language code.
List<FaultGuide> getSeedFaultGuidesForLang(String langCode) {
  return switch (langCode) {
    'en' => seedFaultGuidesEN,
    'es' => seedFaultGuidesES,
    'fr' => seedFaultGuidesFR,
    'de' => seedFaultGuidesDE,
    'ru' => seedFaultGuidesRU,
    _ => seedFaultGuidesTR,
  };
}

/// Active language's built-in fault guides (always stays in sync with AppStrings).
List<FaultGuide> get seedFaultGuides =>
    getSeedFaultGuidesForLang(AppStrings.current.code);
