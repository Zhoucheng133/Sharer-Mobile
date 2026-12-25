import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharer_mobile/data/config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('sharer/config');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'useAuth': true,
      'username': 'alex',
      'password': 'old',
      'port': '9001',
      'langIndex': 2,
    });
    prefs = await SharedPreferences.getInstance();
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'removes legacy secrets only after successfully storing the account',
    () async {
      String? raw;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'load') return raw;
        if (call.method == 'save') raw = call.arguments as String;
        return null;
      });
      final store = ConfigStore();
      final first = await store.load(prefs);
      expect(first.users.single.name, 'alex');
      expect(Config.decode(raw!).users.single.password, 'old');
      expect(prefs.getKeys(), {'langIndex'});
      await store.save(first.copyWith(port: 8910));
      final next = await store.load(prefs);
      expect(next.port, 8910);
      expect(jsonEncode(next.users), jsonEncode(first.users));
    },
  );
  test('a failed Keystore write preserves the previous settings', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'load') return null;
      throw PlatformException(code: 'config');
    });
    await expectLater(
      ConfigStore().load(prefs),
      throwsA(isA<PlatformException>()),
    );
    expect(prefs.getString('password'), 'old');
    expect(prefs.getBool('useAuth'), true);
  });
  test('new and anonymous installations start read only', () async {
    await prefs.setBool('useAuth', false);
    expect(Config.legacy(prefs).users, isEmpty);
    expect(Config.legacy(prefs).readOnly, isTrue);
    await prefs.clear();
    expect(Config.legacy(prefs).readOnly, isTrue);
    expect(Config.legacy(prefs).port, 8080);
  });
}
