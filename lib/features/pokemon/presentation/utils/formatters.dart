/// Número de Pokédex con 3 cifras: 6 → «#006».
String formatDexNumber(int number) => '#${number.toString().padLeft(3, '0')}';

/// Nombre de la API para mostrar: «solar-power» → «Solar power».
String formatApiName(String name) {
  final text = name.replaceAll('-', ' ');
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}