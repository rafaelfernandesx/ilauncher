import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilauncher/main.dart';
import 'package:ilauncher/src/core/services/app_service.dart';
import 'package:ilauncher/src/home/components/dock_apps.dart';
import 'package:ilauncher/src/home/components/launcher_search.dart';
import 'package:installed_apps/installed_apps.dart';

void main() {
  test('O dock prioriza o discador e ignora teclados com iPhone no nome', () {
    final keyboard = AppInfo.create({
      'name': 'iPhone Keyboard',
      'package_name': 'example.keyboard',
    });
    final phone = AppInfo.create({
      'name': 'Telefone',
      'package_name': 'com.google.android.dialer',
    });

    expect(DockApps.select([keyboard, phone]), [phone]);
  });

  testWidgets('A tela inicial funciona sem aplicativos instalados', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 480);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Buscar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Busca abre e fecha a partir da tela inicial', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoSearchTextField), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoSearchTextField), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Busca encontra nomes com acentos ao digitar sem acentos', (
    tester,
  ) async {
    final apps = [
      AppInfo.create({'name': 'Câmera', 'package_name': 'example.camera'}),
      AppInfo.create({'name': 'Mapas', 'package_name': 'example.maps'}),
    ];

    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: Builder(
            builder: (context) => CupertinoButton(
              onPressed: () => showLauncherSearch(context, apps: apps),
              child: const Text('Abrir busca'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir busca'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'camera');
    await tester.pumpAndSettle();

    expect(find.text('Câmera'), findsOneWidget);
    expect(find.text('Mapas'), findsNothing);
  });

  testWidgets('A grade pagina e volta à primeira página quando a lista esvazia',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    const channel = MethodChannel('com.rfx.ilauncher/native');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var catalog = List.generate(30, (index) {
      final suffix = index.toString().padLeft(2, '0');
      return {
        'name': 'Aplicativo $suffix',
        'package_name': 'example.app$index'
      };
    });
    messenger.setMockMethodCallHandler(channel, (_) async => catalog);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await AppService.refresh();

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('Aplicativo 29'), findsNothing);

    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Aplicativo 29'), findsOneWidget);

    catalog = [];
    await AppService.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Aplicativo 29'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
