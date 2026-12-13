import 'dart:io';

Future<void> main() async {
  // Run from the repository root after flutter pub get.
  final generator = await Process.start(Platform.resolvedExecutable, [
    'run',
    'flutter_launcher_icons',
  ], mode: ProcessStartMode.inheritStdio);
  final result = await generator.exitCode;
  if (result != 0) {
    exitCode = result;
    return;
  }

  // flutter_launcher_icons 0.14.4 also matches this unrelated Xcode setting
  // when replacing the icon name. Keep its original boolean value intact.
  final project = File('ios/Runner.xcodeproj/project.pbxproj');
  final source = await project.readAsString();
  final corrected = source.replaceAll(
    'ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = AppIcon;',
    'ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;',
  );
  if (corrected != source) await project.writeAsString(corrected);
}
