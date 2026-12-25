import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharer_mobile/data/config.dart';
import 'package:sharer_mobile/data/server.dart';

void main() {
  test('conflicting port is rejected before calling native code', () async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(socket.close);
    await expectLater(
      const Server().start(Config(port: socket.port), '/unused'),
      throwsA(ServerError.portBusy),
    );
  });
  test('probe verifies guest permissions and auth mode', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) {
      expect(req.uri.path, '/api/auth');
      req.response
        ..write('{"ok":true,"useAuth":false,"readOnly":true}')
        ..close();
    });
    final config = Config(port: server.port);
    expect(await const Server().ready(config), isTrue);
    expect(
      await const Server().ready(config.copyWith(readOnly: false)),
      isFalse,
    );
    expect(
      await const Server().ready(
        config.copyWith(users: [const Account('a', 'p')]),
      ),
      isFalse,
    );
  });
}
