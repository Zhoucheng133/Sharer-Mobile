import 'dart:async';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';
import 'files.dart';
import 'server.dart';

enum Status { idle, starting, online, stopping }

class Controller extends ChangeNotifier {
  Controller(
    this.library,
    this.prefs,
    this.config, {
    this.server = const Server(),
    this.store,
  }) : language = switch (prefs.getInt('langIndex')) {
         final int n when n >= 0 && n < 3 => n,
         _ => null,
       },
       theme =
           ThemeMode.values.elementAtOrNull(
             (prefs.getInt('theme') ?? 0).clamp(0, ThemeMode.values.length - 1),
           ) ??
           ThemeMode.system;
  final Library library;
  final SharedPreferences prefs;
  final Server server;
  final ConfigStore? store;
  Config config;
  ThemeMode theme;
  int? language;
  Status status = Status.idle;
  List<String> addresses = [];
  String? address;
  bool saving = false;
  bool get online => status == Status.online;
  bool get locked => status != Status.idle || saving;
  bool get busy =>
      saving || status == Status.starting || status == Status.stopping;
  String? get url => address == null ? null : 'http://$address:${config.port}';

  void setTheme(ThemeMode value) {
    theme = value;
    prefs.setInt('theme', value.index);
    notifyListeners();
  }

  void setLanguage(int? index) {
    language = index;
    if (index == null) {
      prefs.remove('langIndex');
    } else {
      prefs.setInt('langIndex', index);
    }
    notifyListeners();
  }

  Future<void> change(Config next) async {
    if (locked) return;
    saving = true;
    notifyListeners();
    try {
      await store?.save(next);
      config = next;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  void select(String? ip) {
    address = ip;
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      addresses = await server.addresses();
    } catch (_) {
      addresses = [];
    }
    select(addresses.contains(address) ? address : addresses.firstOrNull);
  }

  Future<void> start() async {
    if (locked) return;
    status = Status.starting;
    notifyListeners();
    try {
      await refresh();
      if (address == null) throw ServerError.noNetwork;
      final names = <String>{};
      for (final user in config.users) {
        if (user.name.trim().isEmpty ||
            user.password.isEmpty ||
            !names.add(user.name)) {
          throw ServerError.account;
        }
        if (user.root.isNotEmpty) {
          try {
            if (!user.root.split('/').every(Library.validName)) {
              throw FileProblem.invalid;
            }
            await library.checkDirectory(p.join(library.root, user.root));
          } catch (_) {
            throw ServerError.root;
          }
        }
      }
      await server.start(config, library.root);
      status = Status.online;
    } catch (_) {
      status = Status.idle;
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Future<void> stop() async {
    if (!online) return;
    status = Status.stopping;
    notifyListeners();
    try {
      await server.stop();
      status = Status.idle;
    } catch (_) {
      status = Status.online;
      rethrow;
    } finally {
      notifyListeners();
    }
  }
}
