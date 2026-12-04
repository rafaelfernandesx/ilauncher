import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ilauncher/src/core/services/app_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Carrega ícones em lotes pequenos sem repetir um pedido pendente',
      () async {
    final channel = const MethodChannel('com.rfx.ilauncher/native');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final batches = <List<String>>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'getAppIcons');
      expect(call.arguments['size'], 120);
      final packages = List<String>.from(call.arguments['packages'] as List);
      batches.add(packages);
      return {
        for (final package in packages)
          package: Uint8List.fromList([int.parse(package.split('.').last)]),
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final requests = [
      for (var i = 0; i < 10; i++) AppService.loadIcon('example.$i', 120),
    ];
    final duplicate = AppService.loadIcon('example.0', 120);
    expect(duplicate, same(requests.first));

    final icons = await Future.wait(requests);
    expect(batches.map((batch) => batch.length), [8, 2]);
    expect(icons.map((bytes) => bytes?.single), List.generate(10, (i) => i));
  });
}
