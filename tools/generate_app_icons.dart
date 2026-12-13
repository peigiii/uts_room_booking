import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;

// Run from the project root: dart run tools/generate_app_icons.dart
void main() {
  final source = img.decodePng(File('assets/logo.png').readAsBytesSync());
  if (source == null) throw StateError('Cannot decode assets/logo.png');

  img.Image resized(int size) =>
      img.copyResize(source, width: size, height: size, interpolation: img.Interpolation.average);

  void writePng(String path, int size) {
    File(path).writeAsBytesSync(img.encodePng(resized(size)));
  }

  for (final entry in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.entries) {
    writePng('android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png', entry.value);
  }

  for (final directory in [
    'ios/Runner/Assets.xcassets/AppIcon.appiconset',
    'macos/Runner/Assets.xcassets/AppIcon.appiconset',
  ]) {
    final contents = jsonDecode(File('$directory/Contents.json').readAsStringSync()) as Map<String, dynamic>;
    for (final entry in contents['images'] as List<dynamic>) {
      final size = double.parse((entry['size'] as String).split('x').first);
      final scale = double.parse((entry['scale'] as String).replaceAll('x', ''));
      writePng('$directory/${entry['filename']}', (size * scale).round());
    }
  }

  writePng('web/favicon.png', 32);
  for (final size in [192, 512]) {
    writePng('web/icons/Icon-$size.png', size);
    writePng('web/icons/Icon-maskable-$size.png', size);
  }

  File('windows/runner/resources/app_icon.ico').writeAsBytesSync(
    img.IcoEncoder().encodeImages([
      for (final size in [16, 24, 32, 48, 64, 128, 256]) resized(size),
    ]),
  );
  stdout.writeln('Updated Android, iOS, macOS, Windows and web icons from assets/logo.png.');
}
