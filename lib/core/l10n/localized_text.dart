import 'app_languages.dart';

class LocalizedText {
  const LocalizedText(this.values);
  const LocalizedText.empty() : values = const {};
  final Map<String, String> values;

  String? of(String languageCode) {
    return values[languageCode] ??
        values[fallbackLanguage] ??
        (values.isEmpty ? null : values.values.first);
  }
}
