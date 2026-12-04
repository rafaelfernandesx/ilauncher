import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilauncher/main.dart';
import 'package:ilauncher/src/core/services/app_service.dart';
import 'package:ilauncher/src/core/services/persist_service.dart';
import 'package:ilauncher/src/home/components/home_date_tile.dart';
import 'package:ilauncher/src/home/home_icon_order.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('A organização antiga preserva grade e dock ao ganhar pastas e widgets',
      () async {
    SharedPreferences.setMockInitialValues({
      'homeIconOrder':
          '{"grid":["launcher:settings","mapas"],"dock":["telefone"]}',
    });
    await Persist.init();
    HomeOrderStore.init();

    final old = HomeOrderStore.current!;
    expect(old.grid, [HomeIconOrder.settings, 'mapas']);
    expect(old.dock, ['telefone']);
    expect(old.folders, isEmpty);

    final order = old
        .createFolder('launcher:folder:1', 'Rotina', 'mapas')
        .addToFolder('launcher:folder:1', 'telefone')
        .toggleWidget(HomeWidgetKind.clock);
    expect(await HomeOrderStore.save(order), true);
    HomeOrderStore.init();
    expect(HomeOrderStore.current?.grid, [
      HomeWidgetKind.clock.id,
      HomeIconOrder.settings,
      'launcher:folder:1',
    ]);
    expect(HomeOrderStore.current?.folders['launcher:folder:1']?.apps, [
      'mapas',
      'telefone',
    ]);
    await HomeOrderStore.save(null);
  });

  testWidgets('Cria uma pasta, adiciona widgets e abre a Biblioteca de Apps',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    const channel = MethodChannel('com.rfx.ilauncher/native');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        channel,
        (_) async => [
              {'name': 'Mapas', 'package_name': 'example.mapas', 'category': 6},
              {'name': 'Notas', 'package_name': 'example.notas', 'category': 7},
              {'name': 'Telefone', 'package_name': 'com.google.android.dialer'},
            ]);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    SharedPreferences.setMockInitialValues({});
    await Persist.init();
    HomeOrderStore.init();
    await AppService.refresh();

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Mapas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Criar pasta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), 'Rotina');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Notas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mover para pasta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rotina').last);
    await tester.pumpAndSettle();
    expect(find.text('Notas'), findsNothing);
    await tester.tap(find.text('Rotina'));
    await tester.pumpAndSettle();
    expect(find.text('Notas'), findsOneWidget);
    expect(find.text('Mapas'), findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar Tela de Início'));
    await tester.pumpAndSettle();
    for (final name in ['Relógio', 'Calendário']) {
      await tester
          .tap(find.widgetWithIcon(CupertinoButton, CupertinoIcons.plus));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Adicionar $name'));
      await tester.pumpAndSettle();
    }
    expect(find.byType(HomeDateTile), findsNWidgets(2));
    await tester.tap(find.text('Concluído'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(-260, 0));
    await tester.pumpAndSettle();
    expect(find.text('Biblioteca de Apps'), findsOneWidget);
    await tester.tap(find.text('Navegação'));
    await tester.pumpAndSettle();
    expect(find.text('Mapas'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
