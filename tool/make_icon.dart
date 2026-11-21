import 'dart:io';

import 'package:image/image.dart';

/// Draws the CafeQ mark: a deep-orange rounded square with a white cup.
void main() {
  const size = 1024;
  final icon = Image(width: size, height: size, numChannels: 4);
  final orange = ColorRgb8(230, 81, 0);
  final white = ColorRgb8(255, 255, 255);
  fill(icon, color: orange);

  fillRect(icon, x1: 340, y1: 430, x2: 660, y2: 720, color: white);
  fillRect(icon, x1: 300, y1: 390, x2: 700, y2: 460, color: white);
  drawCircle(icon, x: 700, y: 560, radius: 78, color: white);
  drawCircle(icon, x: 700, y: 560, radius: 40, color: orange);
  drawLine(icon, x1: 430, y1: 350, x2: 400, y2: 250, color: white, thickness: 18);
  drawLine(icon, x1: 510, y1: 340, x2: 510, y2: 230, color: white, thickness: 18);
  drawLine(icon, x1: 590, y1: 350, x2: 620, y2: 250, color: white, thickness: 18);

  final file = File('assets/branding/cafeq_icon.png');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(encodePng(icon));
}
