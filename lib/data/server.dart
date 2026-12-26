import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'config.dart';

typedef _Start =
    Int Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, Int, Int);
typedef _StartDart =
    int Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>, int, int);

enum ServerError {
  portBusy,
  unavailable,
  account,
  davUsername,
  root,
  noNetwork,
}

class Server {
  const Server({this.libraryPath = 'libserver.so'});
  final String libraryPath;
  DynamicLibrary get _library => DynamicLibrary.open(libraryPath);

  void _start(Config config, String root) {
    final start = _library.lookupFunction<_Start, _StartDart>('StartServices');
    final result = using(
      (arena) => start(
        config.port.toString().toNativeUtf8(allocator: arena),
        root.toNativeUtf8(allocator: arena),
        jsonEncode(config.users).toNativeUtf8(allocator: arena),
        config.readOnly ? 1 : 0,
        config.serviceMask,
      ),
    );
    if (result != 0) {
      throw switch (result) {
        -1 => ServerError.root,
        -2 => ServerError.portBusy,
        -3 => ServerError.account,
        _ => ServerError.unavailable,
      };
    }
  }

  Future<void> stop() => Isolate.run(
    () => _library.lookupFunction<Void Function(), void Function()>(
      'StopServer',
    )(),
  );

  Future<void> start(Config config, String root) async {
    // A dual-stack listener can succeed while the IPv4 port is busy.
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
    // StartServices binds before returning, including in WebDAV-only mode.
    await Isolate.run(() => _start(config, root));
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
