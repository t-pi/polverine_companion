import 'package:material_ui/material_ui.dart';

Color pm25Color(double value) {
  if (value <= 5) return Colors.green;
  if (value <= 9) return Colors.lightGreen;
  if (value <= 20) return Colors.yellow;
  if (value <= 40) return Colors.orange;
  if (value <= 100) return Colors.red;
  return Colors.purple;
}

Color iaqColor(double value) {
  if (value <= 50) return Colors.green;
  if (value <= 100) return Colors.lightGreen;
  if (value <= 150) return Colors.yellow;
  if (value <= 200) return Colors.orange;
  if (value <= 250) return Colors.red;
  return Colors.purple;
}
