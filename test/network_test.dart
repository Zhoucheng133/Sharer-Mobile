import 'dart:convert';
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

  // Supply a host build of core to exercise the same FFI bindings as Android.
  const path = String.fromEnvironment('TEST_SERVER_LIBRARY');
  if (path.isNotEmpty) {
    test(
      'native services expose only selected routes and enforce access',
      () async {
        final root = await Directory.systemTemp.createTemp('sharer-mobile-');
        addTearDown(() => root.delete(recursive: true));
        final server = Server(libraryPath: File(path).absolute.path);
        addTearDown(server.stop);
        final socket = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
        final port = socket.port;
        await socket.close();
        final config = Config(port: port);
        final client = HttpClient()..findProxy = (_) => 'DIRECT';
        addTearDown(() => client.close(force: true));
        Future<void> check(
          String method,
          String route,
          int expected, {
          bool login = false,
        }) async {
          final req = await client.openUrl(
            method,
            Uri.http('127.0.0.1:$port', route),
          );
          if (login) {
            req.headers.set(
              'Authorization',
              'Basic ${base64Encode(utf8.encode("alex:p:a"))}',
            );
          }
          if (method == 'PROPFIND') req.headers.set('Depth', '0');
          if (method == 'PUT') req.write('hello');
          final res = await req.close();
          await res.drain<void>();
          expect(res.statusCode, expected, reason: '$method $route');
        }

        await expectLater(
          server.start(config, '${root.path}/missing'),
          throwsA(ServerError.root),
        );
        await server.start(config, root.path);
        await check('GET', '/api/auth', 200);
        await check('PROPFIND', '/dav', 404);
        await server.stop();

        final dav = config.copyWith(services: Services.dav);
        await server.start(dav, root.path);
        await check('GET', '/api/auth', 404);
        await check('PROPFIND', '/dav', 207);
        await check('PUT', '/dav/file', 201);
        await server.stop();

        await server.start(dav.copyWith(davAtRoot: true), root.path);
        await check('PROPFIND', '/', 207);
        await check('PROPFIND', '/dav', 404);
        await server.stop();

        await Directory('${root.path}/team').create();
        final both = config.copyWith(
          services: Services.both,
          readOnly: true,
          davAtRoot: true,
          users: [const Account('alex', 'p:a', root: 'team')],
        );
        await server.start(both, root.path);
        await check('GET', '/api/auth', 200);
        await check('PROPFIND', '/dav', 401);
        await check('PROPFIND', '/dav', 207, login: true);
        await check('PUT', '/dav/file', 403, login: true);
        await server.stop();

        await server.start(both.copyWith(readOnly: false), root.path);
        await check('PUT', '/dav/file', 201, login: true);
        expect(await File('${root.path}/team/file').readAsString(), 'hello');
      },
    );
  }
}
