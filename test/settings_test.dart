import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilauncher/src/core/services/persist_service.dart';
import 'package:ilauncher/src/core/settings/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Trocar um fundo legado preserva o arquivo selecionado', () async {
    final directory = await Directory.systemTemp.createTemp('ilauncher-test-');
    addTearDown(() => directory.delete(recursive: true));
    final original = await File(
      Settings.defaultWallpaperAsset,
    ).copy('${directory.path}${Platform.pathSeparator}wallpaper_123.jpg');

    SharedPreferences.setMockInitialValues({'_wallpaperPath': original.path});
    await Persist.init();
    await Settings.init();
    expect(Settings.wallpaper.value, FileImage(original));

    expect(await Settings.setWallpaperAsset(Settings.darkWallpaperAsset), true);
    expect(await original.exists(), true);
    await Settings.init();
    expect(Settings.wallpaper.value,
        const AssetImage(Settings.darkWallpaperAsset));
  });
}
