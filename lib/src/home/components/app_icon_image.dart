import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:installed_apps/app_info.dart';

import '../../core/services/app_service.dart';

class AppIconImage extends ImageProvider<AppIconImage> {
  AppIconImage(AppInfo app, this.size)
      : packageName = app.packageName,
        updateTime = app.installedTimestamp,
        versionCode = app.versionCode;

  final String packageName;
  final int updateTime;
  final int versionCode;
  final int size;

  @override
  Future<AppIconImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
          AppIconImage key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(_load(decode));

  Future<ImageInfo> _load(ImageDecoderCallback decode) async {
    final bytes = await AppService.loadIcon(packageName, size);
    if (bytes == null) throw StateError('Ícone indisponível: $packageName');
    final codec = await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    try {
      return ImageInfo(image: (await codec.getNextFrame()).image);
    } finally {
      codec.dispose();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is AppIconImage &&
      other.packageName == packageName &&
      other.updateTime == updateTime &&
      other.versionCode == versionCode &&
      other.size == size;

  @override
  int get hashCode => Object.hash(packageName, updateTime, versionCode, size);
}
