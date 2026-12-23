/// Até uma casa decimal, com vírgula: 3 -> "3", 4.5 -> "4,5".
String formatDecimal(double value) {
  final text = value.toStringAsFixed(1);
  return (text.endsWith('.0') ? text.substring(0, text.length - 2) : text)
      .replaceAll('.', ',');
}
