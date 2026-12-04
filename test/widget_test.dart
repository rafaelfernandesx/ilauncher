import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilauncher/main.dart';
import 'package:ilauncher/src/core/services/app_service.dart';
import 'package:ilauncher/src/core/services/persist_service.dart';
import 'package:ilauncher/src/home/components/dock_apps.dart';
import 'package:ilauncher/src/home/components/launcher_search.dart';
import 'package:ilauncher/src/home/home_icon_order.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

    await tester.timedDrag(
      find.byType(PageView),
      const Offset(-90, 0),
      const Duration(milliseconds: 550),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aplicativo 29'), findsOneWidget);

    catalog = [];
    await AppService.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Aplicativo 29'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pressionar um ícone abre opções e arrastar salva a nova ordem',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({});
    await Persist.init();
    HomeOrderStore.init();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('com.rfx.ilauncher/native');
    final catalog = [
      {'name': 'Alfa', 'package_name': 'example.alfa'},
      {'name': 'Beta', 'package_name': 'example.beta'},
      {'name': 'Telefone', 'package_name': 'com.google.android.dialer'},
    ];
    messenger.setMockMethodCallHandler(channel, (_) async => catalog);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await AppService.refresh();

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Alfa'));
    await tester.pumpAndSettle();
    expect(find.text('Informações do app'), findsOneWidget);
    await tester.tap(find.text('Editar Tela de Início'));
    await tester.pumpAndSettle();

    final start = tester.getCenter(find.text('Alfa'));
    final target = tester.getCenter(find.text('Beta'));
    final gesture = await tester.startGesture(start);
    await gesture.moveBy(const Offset(24, 0));
    await gesture.moveTo(target);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluído'));
    await tester.pumpAndSettle();

    expect(tester.getCenter(find.text('Beta')).dx, lessThan(start.dx + 1));
    HomeOrderStore.init();
    expect(HomeOrderStore.current?.grid, [
      HomeIconOrder.settings,
      'example.beta',
      'example.alfa',
    ]);

    catalog.addAll([
      for (var i = 0; i < 26; i++)
        {
          'name': 'Extra ${i.toString().padLeft(2, '0')}',
          'package_name': 'example.extra$i',
        },
    ]);
    await AppService.refresh();
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Beta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar Tela de Início'));
    await tester.pumpAndSettle();

    final viewport = tester.getRect(find.byType(PageView));
    final beta = tester.getCenter(find.text('Beta'));
    final acrossPages = await tester.startGesture(beta);
    await acrossPages.moveBy(const Offset(24, 0));
    await acrossPages.moveTo(Offset(viewport.right - 4, beta.dy));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(find.text('Extra 25'), findsOneWidget);
    await acrossPages.moveTo(tester.getCenter(find.text('Extra 25')));
    await tester.pump();
    await acrossPages.up();
    await tester.pumpAndSettle();
    expect(HomeOrderStore.current?.grid.last, 'example.beta');

    expect(tester.takeException(), isNull);
    await HomeOrderStore.save(null);
  });

  test('Soltar sobre um dock cheio troca os ícones sem perder aplicativos', () {
    const layout = HomeIconOrder(
      grid: [HomeIconOrder.settings, 'mapas'],
      dock: ['telefone', 'mensagens', 'navegador', 'camera'],
    );

    final moved = layout.move('mapas', IconArea.dock, 'camera');
    expect(moved.dock, ['telefone', 'mensagens', 'navegador', 'mapas']);
    expect(moved.grid, [HomeIconOrder.settings, 'camera']);
  });
}
