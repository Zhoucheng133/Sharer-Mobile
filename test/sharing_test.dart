import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharer_mobile/data/config.dart';
import 'package:sharer_mobile/data/controller.dart';
import 'package:sharer_mobile/data/files.dart';
import 'package:sharer_mobile/data/server.dart';
import 'package:sharer_mobile/main.dart';

class FakeServer extends Server {
  int starts = 0;
  List<String> ips = ['192.168.100.200'];
  @override
  Future<List<String>> addresses() async => ips;
  @override
  Future<void> start(Config config, String root) async {
    starts++;
  }

  @override
  Future<void> stop() async {}
}

void main() {
  late SharedPreferences prefs;
  late FakeServer api;
  late Controller model;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'useAuth': true,
      'username': 'guest',
      'password': 'a:b',
      'port': '9000',
    });
    prefs = await SharedPreferences.getInstance();
    api = FakeServer();
    model = Controller(Library('/files'), prefs, const Config(), server: api);
  });
  test('migrates the enabled login and encodes the Go account schema', () {
    final legacy = Config.legacy(prefs);
    expect(legacy.port, 9000);
    expect(legacy.readOnly, isFalse);
    final config = legacy.copyWith(
      users: [
        ...legacy.users,
        const Account('朋友', '"abc', readOnly: true, root: '照片'),
      ],
    );
    final users = jsonDecode(
      jsonEncode(Config.decode(jsonEncode(config)).users),
    );
    expect(users, [
      {'name': 'guest', 'password': 'a:b', 'readonly': false},
      {'name': '朋友', 'password': '"abc', 'readonly': true, 'root': '照片'},
    ]);
    expect(Config.parsePort('0x1234'), isNull);
    expect(Config.parsePort('1023'), isNull);
    expect(Config.parsePort('65536'), isNull);
    expect(Config.parsePort('65535'), 65535);
  });
  test('serializes starts and locks settings until stopped', () async {
    await Future.wait([model.start(), model.start()]);
    expect(api.starts, 1);
    expect(model.online, isTrue);
    await model.change(const Config(port: 9000));
    expect(model.url, 'http://192.168.100.200:8080');
    await model.stop();
    await model.change(const Config(port: 9000));
    expect(model.config.port, 9000);
  });
  test('failure never falls back to anonymous sharing', () async {
    api.ips = [];
    await expectLater(model.start(), throwsA(ServerError.noNetwork));
    api.ips = ['10.0.0.1'];
    await model.change(
      const Config(users: [Account('a', 'p'), Account('a', 'p2')]),
    );
    await expectLater(model.start(), throwsA(ServerError.account));
    await model.change(
      const Config(users: [Account('a', 'p', root: '../secret')]),
    );
    await expectLater(model.start(), throwsA(ServerError.root));
    expect(api.starts, 0);
    expect(model.locked, isFalse);
  });
  testWidgets('small screens, language, status and navigation', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(Sharer(model));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start sharing'));
    await tester.pumpAndSettle();
    expect(find.text('Stop sharing'), findsOneWidget);
    await tester.tap(find.text('Stop sharing'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Read only for everyone'), findsOneWidget);
    model.setLanguage(1);
    await tester.pumpAndSettle();
    expect(find.text('全局只读'), findsOneWidget);
    model.setTheme(ThemeMode.dark);
    model.setLanguage(2);
    await tester.pumpAndSettle();
    expect(find.text('全部唯讀'), findsOneWidget);
  });
}
