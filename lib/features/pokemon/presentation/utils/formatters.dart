import '../../../../core/l10n/localized_text.dart';

String formatDexNumber(int number) => '#${number.toString().padLeft(3, '0')}';

String formatApiName(String name) {
  final text = name.replaceAll('-', ' ');
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

String localizedName(LocalizedText names, String apiName, String language) {
  return names.of(language) ?? formatApiName(apiName);
}
