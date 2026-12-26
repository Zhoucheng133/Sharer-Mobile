import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharer_mobile/data/config.dart';
import 'package:sharer_mobile/data/controller.dart';
import 'package:sharer_mobile/data/files.dart';
import 'package:sharer_mobile/data/server.dart';
import 'package:sharer_mobile/main.dart';
import 'package:sharer_mobile/ui/beacon.dart';
import 'package:sharer_mobile/ui/sharing_card.dart';

class FakeServer extends Server {
  int starts = 0;
  int stops = 0;
  Completer<void>? pending;
  List<String> ips = ['192.168.100.200'];
  @override
  Future<List<String>> addresses() async => ips;
  @override
  Future<void> start(Config config, String root) async {
    starts++;
    await pending?.future;
  }

  @override
  Future<void> stop() async {
    stops++;
    await pending?.future;
  }
}

double beaconProgress(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.byWidgetPredicate((w) => w is CustomPaint && w.painter is Beacon),
  );
  return (paint.painter as Beacon).progress;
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
  test(
    'only reports completed changes and preserves state on failure',
    () async {
      final states = <bool>[];
      model.addListener(() => states.add(model.online));
      api.pending = Completer();
      final start = model.start();
      await model.start();
      await model.change(const Config(services: Services.dav));
      expect(model.config.services, Services.web);
      expect(states, isEmpty);
      expect(model.online, isFalse);
      api.pending!.complete();
      await start;
      expect(states, [true]);
      expect(api.starts, 1);

      api.pending = Completer();
      final stop = model.stop();
      await model.stop();
      expect(api.stops, 1);
      expect(states, [true]);
      expect(model.online, isTrue);
      api.pending!.completeError(ServerError.unavailable);
      await expectLater(stop, throwsA(ServerError.unavailable));
      expect(model.online, isTrue);
      api.pending = null;
      await model.stop();
      expect(model.online, isFalse);
      expect(model.locked, isFalse);
    },
  );
  test('WebDAV forbids colons in usernames only', () async {
    const config = Config(users: [Account('a:b', 'p:q')]);
    await model.change(config);
    await model.start();
    await model.stop();
    await model.change(config.copyWith(services: Services.both));
    await expectLater(model.start(), throwsA(ServerError.davUsername));
    expect(api.starts, 1);
    expect(model.online, isFalse);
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
  testWidgets('beacon animates and can reverse without jumping', (
    tester,
  ) async {
    await tester.pumpWidget(Sharer(model));
    await tester.pumpAndSettle();
    expect(beaconProgress(tester), 0);
    await model.start();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final half = beaconProgress(tester);
    expect(half, inExclusiveRange(0, 1));
    await model.stop();
    await tester.pump();
    expect(beaconProgress(tester), closeTo(half, 0.001));
    await tester.pump(const Duration(milliseconds: 400));
    expect(beaconProgress(tester), inExclusiveRange(0, half));
    await tester.pumpAndSettle();
    expect(beaconProgress(tester), 0);
  });
  testWidgets('reduced motion skips the beacon transition', (tester) async {
    Widget card(bool online) => MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: SharingCard(
          online: online,
          services: Services.web,
          onToggle: () {},
        ),
      ),
    );
    await tester.pumpWidget(card(false));
    expect(beaconProgress(tester), 0);
    await tester.pumpWidget(card(true));
    await tester.pump();
    expect(beaconProgress(tester), 1);
  });
  testWidgets('service picker, standalone root and shared port addresses', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(Sharer(model));
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byIcon(Icons.settings_outlined));
    await tap(find.text('Services'));
    await tap(find.text('WebDAV'));
    expect(model.davUrl, '${model.url}/dav');
    await tap(find.byType(Switch).first);
    expect(model.davUrl, model.url);
    await tap(find.text('Services'));
    await tap(find.text('Web + WebDAV'));
    expect(model.davUrl, '${model.url}/dav');
    expect(find.text('Omit /dav from the WebDAV address'), findsNothing);
    await tap(find.text('Sharing'));
    await tap(find.text('Start sharing'));
    await tap(find.text('Start sharing').last);
    expect(find.text(model.davUrl!), findsOneWidget);
    expect(find.text(model.url!), findsOneWidget);
    expect(find.text('Copy'), findsNWidgets(2));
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
    expect(find.text('Anyone on the network'), findsOneWidget);
    await tester.tap(find.text('Start sharing').last);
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
