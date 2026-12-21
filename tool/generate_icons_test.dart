// Generates Pruno's app icons for Windows (.ico) and macOS (AppIcon set).
// Run:  flutter test tool/generate_icons_test.dart
//
// The mark is a "P" whose bowl is a disk-usage ring with a gap: the space
// Pruno gives back.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void paintIcon(Canvas canvas, double size) {
  final s = size / 1024;
  canvas.scale(s);

  // Rounded-square background with a teal gradient.
  final bg = RRect.fromRectAndRadius(const Rect.fromLTWH(40, 40, 944, 944), const Radius.circular(210));
  canvas.drawRRect(
    bg,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(40, 40),
        const Offset(984, 984),
        [const Color(0xFF2DD4BF), const Color(0xFF0F766E)],
      ),
  );

  final white = Paint()..color = const Color(0xFFFFFFFF);
  // Stem of the P.
  canvas.drawRRect(
    RRect.fromRectAndRadius(const Rect.fromLTWH(290, 225, 120, 565), const Radius.circular(60)),
    white,
  );

  // Bowl: a ring drawn as two arcs with a gap at the lower right.
  const center = Offset(520, 440);
  const radius = 170.0;
  final ring = Rect.fromCircle(center: center, radius: radius);
  double rad(double deg) => deg * math.pi / 180;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 110
    ..strokeCap = StrokeCap.butt
    ..color = const Color(0xFFFFFFFF);
  canvas.drawArc(ring, rad(180), rad(232), false, stroke); // left → top → right
  canvas.drawArc(ring, rad(100), rad(80), false, stroke); // bottom back to the stem
  // The freed space: a faint arc in the gap.
  canvas.drawArc(
    ring,
    rad(418),
    rad(36),
    false,
    stroke..color = const Color(0x66FFFFFF),
  );
}

Future<Uint8List> renderPng(int size) async {
  final recorder = ui.PictureRecorder();
  paintIcon(Canvas(recorder), size.toDouble());
  final image = await recorder.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

/// An .ico file holding PNG images (supported since Windows Vista).
Uint8List buildIco(Map<int, Uint8List> pngs) {
  final entries = pngs.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  final header = BytesBuilder()
    ..add(_u16(0))
    ..add(_u16(1)) // type: icon
    ..add(_u16(entries.length));
  var offset = 6 + 16 * entries.length;
  final dir = BytesBuilder();
  for (final e in entries) {
    final dim = e.key >= 256 ? 0 : e.key; // 0 means 256
    dir
      ..addByte(dim)
      ..addByte(dim)
      ..addByte(0) // palette
      ..addByte(0) // reserved
      ..add(_u16(1)) // planes
      ..add(_u16(32)) // bits per pixel
      ..add(_u32(e.value.length))
      ..add(_u32(offset));
    offset += e.value.length;
  }
  final out = BytesBuilder()
    ..add(header.toBytes())
    ..add(dir.toBytes());
  for (final e in entries) {
    out.add(e.value);
  }
  return out.toBytes();
}

Uint8List _u16(int v) => Uint8List(2)..buffer.asByteData().setUint16(0, v, Endian.little);
Uint8List _u32(int v) => Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little);

void main() {
  test('generate icons', () async {
    await TestWidgetsFlutterBinding.ensureInitialized().runAsync(() async {
      final png1024 = await renderPng(1024);
      File('assets/icon/pruno.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png1024);

      final ico = {for (final s in [16, 24, 32, 48, 64, 128, 256]) s: await renderPng(s)};
      File('windows/runner/resources/app_icon.ico').writeAsBytesSync(buildIco(ico));

      const mac = 'macos/Runner/Assets.xcassets/AppIcon.appiconset';
      for (final s in [16, 32, 64, 128, 256, 512, 1024]) {
        File('$mac/app_icon_$s.png').writeAsBytesSync(await renderPng(s));
      }
    });
  });
}
