import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'src/core/services/app_service.dart';
import 'src/core/services/navigation_service.dart';
import 'src/core/services/persist_service.dart';
import 'src/core/settings/settings.dart';
import 'src/home/home_icon_order.dart';
import 'src/home/pages/home_page.dart';
import 'src/settings/settings_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Persist.init();
  HomeOrderStore.init();
  await Settings.init();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const MyApp());
  unawaited(AppService.init());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(AppService.refresh()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Brightness>(
      valueListenable: Settings.getBrightness,
      builder: (context, brightness, child) {
        return CupertinoApp(
          title: 'iLauncher',
          debugShowCheckedModeBanner: false,
          theme: CupertinoThemeData(brightness: brightness),
          navigatorKey: NavigationService().navigatorKey,
          home: const HomePage(),
          routes: settingsRoutes,
        );
      },
    );
  }
}
