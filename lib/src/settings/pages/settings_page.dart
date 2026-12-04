import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/app_service.dart';
import '../../core/settings/settings.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final isDark = CupertinoTheme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: CupertinoColors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: CupertinoColors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground,
        child: SafeArea(
          top: true,
          child: CustomScrollView(
            slivers: [
              const CupertinoSliverNavigationBar(
                largeTitle: Text('Ajustes'),
              ),
              SliverList(
                delegate: SliverChildListDelegate([
                  _wallpaperPreview,
                  CupertinoListSection.insetGrouped(
                    header: _sectionTitle('APARÊNCIA'),
                    children: [
                      CupertinoListTile(
                        leading: _tileIcon(
                          CupertinoIcons.moon_stars_fill,
                          CupertinoColors.systemIndigo,
                        ),
                        title: const Text('Tema'),
                        trailing: SizedBox(
                          width: 172,
                          child: ValueListenableBuilder<Brightness>(
                            valueListenable: Settings.getBrightness,
                            builder: (_, brightness, __) {
                              return CupertinoSlidingSegmentedControl<
                                  Brightness>(
                                groupValue: brightness,
                                children: const {
                                  Brightness.light: Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 6),
                                    child: Text('Claro'),
                                  ),
                                  Brightness.dark: Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 6),
                                    child: Text('Escuro'),
                                  ),
                                },
                                onValueChanged: (choice) {
                                  if (choice != null) {
                                    Settings.setBrightness(choice);
                                  }
                                },
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  CupertinoListSection.insetGrouped(
                    header: _sectionTitle('PAPEL DE PAREDE'),
                    footer: _sectionNote(
                      'Personaliza apenas o fundo do iLauncher.',
                    ),
                    children: [
                      ValueListenableBuilder<ImageProvider<Object>>(
                        valueListenable: Settings.wallpaper,
                        builder: (_, provider, __) => Column(
                          children: [
                            _bundledWallpaperTile(
                              asset: Settings.defaultWallpaperAsset,
                              label: 'Colorido',
                              current: provider,
                            ),
                            _bundledWallpaperTile(
                              asset: Settings.darkWallpaperAsset,
                              label: 'Noturno',
                              current: provider,
                            ),
                          ],
                        ),
                      ),
                      CupertinoListTile(
                        leading: _tileIcon(
                          CupertinoIcons.photo_on_rectangle,
                          CupertinoColors.systemPurple,
                        ),
                        title: const Text('Escolher da galeria'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: _pickFromGallery,
                      ),
                      CupertinoListTile(
                        leading: _tileIcon(
                          CupertinoIcons.arrow_counterclockwise,
                          CupertinoColors.systemOrange,
                        ),
                        title: const Text('Restaurar padrão'),
                        onTap: () => _changeWallpaper(Settings.resetWallpaper),
                      ),
                    ],
                  ),
                  CupertinoListSection.insetGrouped(
                    header: _sectionTitle('SISTEMA'),
                    footer: _sectionNote(
                      'Abra as configurações do Android para definir este '
                      'launcher como padrão.',
                    ),
                    children: [
                      CupertinoListTile(
                        leading: _tileIcon(
                          CupertinoIcons.square_grid_2x2_fill,
                          CupertinoColors.systemGreen,
                        ),
                        title: const Text('Launcher padrão'),
                        subtitle: const Text('Configurações do Android'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: _openHomeSettings,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          letterSpacing: 0.3,
          fontWeight: FontWeight.w500,
          color: CupertinoColors.systemGrey,
        ),
      );

  Widget _sectionNote(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          color: CupertinoColors.systemGrey,
        ),
      );

  Widget get _wallpaperPreview {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: ValueListenableBuilder<ImageProvider<Object>>(
        valueListenable: Settings.wallpaper,
        builder: (_, provider, __) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 144,
                  width: double.infinity,
                  child: Image(
                    image: provider,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: CupertinoColors.systemGrey5,
                      alignment: Alignment.center,
                      child: const Icon(
                        CupertinoIcons.photo,
                        size: 40,
                        color: CupertinoColors.systemGrey,
                      ),
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'Fundo atual do launcher',
                  style: TextStyle(
                    fontSize: 12,
                    color: CupertinoColors.systemGrey,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bundledWallpaperTile({
    required String asset,
    required String label,
    required ImageProvider<Object> current,
  }) {
    final bool selected = current is AssetImage && current.assetName == asset;
    return CupertinoListTile(
      leadingSize: 32,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: CupertinoColors.systemGrey5,
              child: const Icon(CupertinoIcons.photo,
                  size: 18, color: CupertinoColors.systemGrey),
            ),
          ),
        ),
      ),
      title: Text(label),
      trailing: selected
          ? const Icon(
              CupertinoIcons.check_mark,
              color: CupertinoColors.systemBlue,
              size: 20,
            )
          : null,
      onTap: () => _changeWallpaper(() => Settings.setWallpaperAsset(asset)),
    );
  }

  Widget _tileIcon(IconData icon, Color color) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 17, color: CupertinoColors.white),
    );
  }

  Future<void> _pickFromGallery() => _changeWallpaper(() async {
        final XFile? image = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 2160,
          maxHeight: 2880,
          requestFullMetadata: false,
        );
        if (image == null || !mounted) return null;
        return Settings.setWallpaper(image.path);
      });

  Future<void> _changeWallpaper(Future<bool?> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      if (await action() != false || !mounted) return;
      await _showWallpaperError();
    } catch (_) {
      if (mounted) await _showWallpaperError();
    } finally {
      _busy = false;
    }
  }

  Future<void> _showWallpaperError() => _showMessage(
        'Não foi possível alterar o fundo',
        'Tente novamente ou escolha outra imagem.',
      );

  Future<void> _openHomeSettings() async {
    if (_busy) return;
    _busy = true;
    try {
      final bool opened = await AppService.openHomeSettings();
      if (!opened && mounted) {
        await _showMessage(
          'Não foi possível abrir',
          'As configurações do launcher não estão disponíveis.',
        );
      }
    } catch (_) {
      if (mounted) {
        await _showMessage(
          'Não foi possível abrir',
          'Este Android não permite abrir as configurações do launcher.',
        );
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _showMessage(String title, String message) async {
    await showCupertinoDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <CupertinoDialogAction>[
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}
