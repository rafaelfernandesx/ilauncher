import 'package:installed_apps/app_info.dart';

/// Identidades de apps que normalmente ocupam o dock do iPhone.
enum DockAppKind { phone, messages, browser, camera }

/// Escolhe até quatro apps para o dock.
///
/// A prioridade é telefone, mensagens, navegador e câmera. Quando nenhum desses
/// apps é encontrado, usa os primeiros apps instalados para o dock não ficar
/// vazio. Os apps escolhidos são removidos da grade pela home.
abstract final class DockApps {
  static const List<DockAppKind> _priority = <DockAppKind>[
    DockAppKind.phone,
    DockAppKind.messages,
    DockAppKind.browser,
    DockAppKind.camera,
  ];

  static const _preferredPackages = {
    DockAppKind.phone: {
      'com.google.android.dialer',
      'com.android.dialer',
      'com.samsung.android.dialer',
    },
    DockAppKind.messages: {
      'com.google.android.apps.messaging',
      'com.android.mms',
      'com.samsung.android.messaging',
    },
    DockAppKind.browser: {'com.android.chrome', 'com.android.browser'},
    DockAppKind.camera: {
      'com.android.camera',
      'com.google.android.GoogleCamera',
      'com.sec.android.app.camera',
    },
  };

  static List<AppInfo> select(List<AppInfo> apps) {
    final List<AppInfo> candidates = <AppInfo>[];
    final Set<String> seen = <String>{};

    for (final AppInfo app in apps) {
      if (seen.add(app.packageName)) {
        candidates.add(app);
      }
    }

    final List<AppInfo> selected = <AppInfo>[];
    final Set<String> selectedPackages = <String>{};

    for (final DockAppKind kind in _priority) {
      final preferred = _preferredPackages[kind]!;
      final available = candidates.where(
        (app) => !selectedPackages.contains(app.packageName),
      );
      final matches = available.where((app) => _kindOf(app) == kind);
      final match = available
              .where((app) => preferred.contains(app.packageName))
              .firstOrNull ??
          matches.where((app) => app.isSystemApp).firstOrNull ??
          matches.firstOrNull;
      if (match == null) continue;
      selected.add(match);
      selectedPackages.add(match.packageName);
    }

    if (selected.isEmpty) {
      selected.addAll(candidates.take(4));
    }

    return selected;
  }

  static DockAppKind? _kindOf(AppInfo app) {
    final String packageName = app.packageName.toLowerCase();
    final String name = app.name.toLowerCase();

    bool containsAny(String value, List<String> needles) {
      return needles.any(value.contains);
    }

    if (packageName.contains('dialer') ||
        const <String>[
          'telefone',
          'phone',
          'discador',
          'discagem',
          'dialer',
        ].contains(name)) {
      return DockAppKind.phone;
    }

    if (containsAny(packageName, const <String>[
          'messaging',
          'messages',
          'mms',
          'sms',
          'textra',
          'chomp',
        ]) ||
        containsAny(name, const <String>[
          'mensagens',
          'mensagem',
          'messages',
          'sms',
        ])) {
      return DockAppKind.messages;
    }

    if (containsAny(packageName, const <String>[
          'chrome',
          'firefox',
          'browser',
          'opera',
          'brave',
          'vivaldi',
          'sbrowser',
          'emmx',
          'duckduckgo',
        ]) ||
        containsAny(name, const <String>[
          'navegador',
          'browser',
          'internet',
          'chrome',
          'firefox',
          'edge',
          'opera',
          'brave',
          'vivaldi',
          'duckduckgo',
        ])) {
      return DockAppKind.browser;
    }

    if (containsAny(packageName, const <String>[
          'camera',
          'gcamera',
          'snapcam',
          'opencamera',
        ]) ||
        containsAny(name, const <String>[
          'câmera',
          'camera',
        ])) {
      return DockAppKind.camera;
    }

    return null;
  }
}
