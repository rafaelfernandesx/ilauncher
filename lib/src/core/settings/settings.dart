import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../services/persist_service.dart';

/// Tema e papel de parede do launcher.
class Settings {
  Settings._();

  /// Fundo colorido empacotado (padrão).
  static const String defaultWallpaperAsset = 'assets/images/bg/bg2.jpg';

  /// Fundo escuro empacotado.
  static const String darkWallpaperAsset = 'assets/images/bg/bg1.jpg';

  static const _bundledWallpapers = <String>{
    defaultWallpaperAsset,
    darkWallpaperAsset,
  };

  // Chave antiga, preservada para compatibilidade com instalações existentes.
  static const String _wallpaperPathKey = '_wallpaperPath';
  static const String _brightnessKey = '_brightness';
  static const String _wallpaperDirectory = 'wallpapers';

  // Somente arquivos com este nome, dentro de _wallpaperDirectory, podem ser
  // apagados. Caminhos legados vindos da galeria nunca são tocados.
  static final RegExp _ownedFileName =
      RegExp(r'^wallpaper_\d+(\.[A-Za-z0-9]{1,8})?$');

  static final ValueNotifier<ImageProvider<Object>> _wallpaper =
      ValueNotifier<ImageProvider<Object>>(
    const AssetImage(defaultWallpaperAsset),
  );

  static final _brightness = ValueNotifier(Brightness.light);
  static bool _changingWallpaper = false;

  /// Imagem de fundo atual. A home deve ouvir este notificador para receber a
  /// troca de fundo imediatamente (inclusive após voltar dos Ajustes).
  static ValueListenable<ImageProvider<Object>> get wallpaper => _wallpaper;

  static ValueListenable<Brightness> get getBrightness => _brightness;

  static void setBrightness(Brightness brightness) {
    _brightness.value = brightness;
    unawaited(_persistBrightness(brightness));
  }

  /// Carrega tema e fundo salvos. Deve ser aguardado após `Persist.init()`.
  static Future<void> init() async {
    _brightness.value = Persist.getBool(_brightnessKey) == true
        ? Brightness.dark
        : Brightness.light;

    final stored = Persist.getString(_wallpaperPathKey);
    if (stored == null ||
        stored.isEmpty ||
        _bundledWallpapers.contains(stored)) {
      _wallpaper.value = AssetImage(
        stored == null || stored.isEmpty ? defaultWallpaperAsset : stored,
      );
      return;
    }

    final File file = File(stored);
    if (await _fileExists(file)) {
      // Caminho legado (galeria) pode ser exibido, mas nunca é apagado.
      _wallpaper.value = FileImage(file);
      return;
    }

    // Arquivo removido (limpeza externa, restore ou atualização): volta ao
    // padrão e remove a referência inválida para não tentar carregá-la de novo.
    await _saveWallpaperPath(defaultWallpaperAsset);
    _wallpaper.value = const AssetImage(defaultWallpaperAsset);
  }

  /// Aplica um dos fundos empacotados apenas ao launcher.
  static Future<bool> setWallpaperAsset(String asset) async {
    if (!_bundledWallpapers.contains(asset) || _changingWallpaper) return false;
    _changingWallpaper = true;
    try {
      return await _applyWallpaper(asset, AssetImage(asset));
    } finally {
      _changingWallpaper = false;
    }
  }

  /// Importa uma foto sem depender da disponibilidade futura da galeria.
  static Future<bool> setWallpaper(String path) async {
    if (path.trim().isEmpty || _changingWallpaper) return false;
    _changingWallpaper = true;
    try {
      final copy = await _copyToPersistentDirectory(File(path));
      if (copy == null) return false;
      if (await _applyWallpaper(copy.path, FileImage(copy))) return true;
      await _deleteOwnedWallpaper(copy.path);
      return false;
    } finally {
      _changingWallpaper = false;
    }
  }

  /// Restaura o fundo colorido padrão do launcher.
  static Future<bool> resetWallpaper() =>
      setWallpaperAsset(defaultWallpaperAsset);

  static Future<bool> _applyWallpaper(
    String path,
    ImageProvider<Object> image,
  ) async {
    if (!await _saveWallpaperPath(path)) return false;
    final previous = _wallpaper.value;
    _wallpaper.value = image;
    if (previous is FileImage && previous.file.path != path) {
      await _deleteOwnedWallpaper(previous.file.path);
    }
    return true;
  }

  static Future<bool> _fileExists(File file) async {
    try {
      return await file.exists();
    } catch (_) {
      return false;
    }
  }

  static Future<File?> _copyToPersistentDirectory(File source) async {
    final Directory? directory = await _ownedDirectory();
    if (directory == null) return null;
    try {
      await directory.create(recursive: true);
      final String name =
          'wallpaper_${DateTime.now().microsecondsSinceEpoch}${_extensionOf(source.path)}';
      final File copy = File(
        '${directory.path}${Platform.pathSeparator}$name',
      );
      await source.copy(copy.path);
      return copy;
    } catch (_) {
      return null;
    }
  }

  static Future<Directory?> _ownedDirectory() async {
    try {
      final Directory documents = await getApplicationDocumentsDirectory();
      return Directory(
        '${documents.path}${Platform.pathSeparator}$_wallpaperDirectory',
      );
    } catch (_) {
      return null;
    }
  }

  /// Apaga apenas cópias criadas por [setWallpaper] dentro do diretório
  /// privado `wallpapers`. Qualquer caminho legado de galeria é preservado.
  static Future<void> _deleteOwnedWallpaper(String path) async {
    final String name = path.split(RegExp(r'[\\/]')).last;
    if (!_ownedFileName.hasMatch(name)) return;

    final Directory? directory = await _ownedDirectory();
    if (directory == null) return;

    final File file = File(path);
    if (file.parent.path != directory.path) return;

    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Falha ao limpar arquivo antigo não impede a troca.
    }
  }

  static String _extensionOf(String path) {
    final String name = path.split(RegExp(r'[\\/]')).last;
    final int dot = name.lastIndexOf('.');
    if (dot <= 0 || dot >= name.length - 1) return '.jpg';
    final String extension = name.substring(dot);
    return RegExp(r'^\.[A-Za-z0-9]{1,8}$').hasMatch(extension)
        ? extension
        : '.jpg';
  }

  static Future<bool> _saveWallpaperPath(String path) async {
    try {
      return await Persist.setString(_wallpaperPathKey, path);
    } catch (_) {
      return false;
    }
  }

  static Future<void> _persistBrightness(Brightness brightness) async {
    try {
      await Persist.setBool(_brightnessKey, brightness == Brightness.dark);
    } catch (_) {
      // Mantém o tema aplicado na sessão mesmo se não persistir.
    }
  }
}
