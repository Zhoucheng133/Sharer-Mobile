import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'config.dart';

typedef _Start =
    Void Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Int>);
typedef _StartDart =
    void Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Pointer<Int>);

enum ServerError { portBusy, unavailable, account, root, noNetwork }

class Server {
  const Server();
  static DynamicLibrary get _library => DynamicLibrary.open('libserver.so');

  static void _start(Config config, String root) {
    final start = _library.lookupFunction<_Start, _StartDart>('StartServer');
    using((arena) {
      final flag = arena<Int>()..value = config.readOnly ? 1 : 0;
      start(
        config.port.toString().toNativeUtf8(allocator: arena),
        root.toNativeUtf8(allocator: arena),
        jsonEncode(config.users).toNativeUtf8(allocator: arena),
        flag,
      );
    });
  }

  Future<void> stop() => Isolate.run(
    () => _library.lookupFunction<Void Function(), void Function()>(
      'StopServer',
    )(),
  );

  Future<void> start(Config config, String root) async {
    // The void C API logs bind errors without reporting them to the caller.
    try {
      final local = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        config.port,
      );
      await local.close();
      final probe = await ServerSocket.bind(
        InternetAddress.anyIPv4,
        config.port,
      );
      await probe.close();
    } on SocketException {
      throw ServerError.portBusy;
    }
    try {
      await Isolate.run(() => _start(config, root));
      for (int i = 0; i < 10; i++) {
        if (await ready(config)) return;
        await Future<void>.delayed(const Duration(milliseconds: 120));
      }
      throw ServerError.unavailable;
    } catch (_) {
      await stop();
      rethrow;
    }
  }

  Future<bool> ready(Config config) async {
    final client = HttpClient()..findProxy = (_) => 'DIRECT';
    Future<bool> check() async {
      final request = await client.getUrl(
        Uri.http('127.0.0.1:${config.port}', '/api/auth'),
      );
      request.followRedirects = false;
      final response = await request.close();
      if (response.statusCode != 200) return false;
      final data = jsonDecode(await response.transform(utf8.decoder).join());
      return data['ok'] == true &&
          data['useAuth'] == config.users.isNotEmpty &&
          data['readOnly'] == (config.users.isNotEmpty || config.readOnly);
    }

    try {
      return await check().timeout(const Duration(milliseconds: 600));
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<List<String>> addresses() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    );
    int priority(String name) => name.startsWith('wlan')
        ? 0
        : name.startsWith('eth')
        ? 1
        : 2;
    interfaces.sort((a, b) => priority(a.name).compareTo(priority(b.name)));
    return {
      for (final i in interfaces)
        for (final a in i.addresses)
          if (!a.isLoopback && !a.isLinkLocal) a.address,
    }.toList();
  }
}
