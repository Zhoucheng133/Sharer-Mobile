import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Services {
  web(1),
  dav(2),
  both(3);

  const Services(this.mask);
  final int mask;
  bool get hasWeb => this != dav;
  bool get hasDav => this != web;

  // HTTP Basic separates the username from the password with a colon.
  bool supportsUsername(String name) => !hasDav || !name.contains(':');
}

class Account {
  const Account(
    this.name,
    this.password, {
    this.readOnly = false,
    this.root = '',
  });
  final String name, password, root;
  final bool readOnly;
  Map<String, Object> toJson() => {
    'name': name,
    'password': password,
    'readonly': readOnly,
    if (root.isNotEmpty) 'root': root,
  };
  factory Account.fromJson(Map<String, dynamic> data) => Account(
    data['name'],
    data['password'],
    readOnly: data['readonly'] ?? false,
    root: data['root'] ?? '',
  );
}

class Config {
  const Config({
    this.port = 8080,
    this.readOnly = false,
    this.users = const [],
    this.services = Services.web,
    this.davAtRoot = false,
  });
  final int port;
  final bool readOnly;
  final List<Account> users;
  final Services services;
  final bool davAtRoot;

  // StartServices reserves bit 4 for standalone WebDAV at the root.
  bool get useDavRoot => services == Services.dav && davAtRoot;
  int get serviceMask => useDavRoot ? services.mask | 4 : services.mask;

  static int? parsePort(String value) {
    final number = int.tryParse(value.trim(), radix: 10);
    return number != null && number >= 1024 && number <= 65535 ? number : null;
  }

  Config copyWith({
    int? port,
    bool? readOnly,
    List<Account>? users,
    Services? services,
    bool? davAtRoot,
  }) => Config(
    port: port ?? this.port,
    readOnly: readOnly ?? this.readOnly,
    users: users ?? this.users,
    services: services ?? this.services,
    davAtRoot: davAtRoot ?? this.davAtRoot,
  );
  Map<String, Object> toJson() => {
    'port': port,
    'readonly': readOnly,
    'users': users,
    'services': services.name,
    'davAtRoot': davAtRoot,
  };
  factory Config.decode(String value) {
    final data = jsonDecode(value) as Map<String, dynamic>;
    return Config(
      port: data['port'],
      readOnly: data['readonly'],
      users: [for (final item in data['users']) Account.fromJson(item)],
      services: Services.values.firstWhere(
        (mode) => mode.name == data['services'],
        orElse: () => Services.web,
      ),
      davAtRoot: data['davAtRoot'] ?? false,
    );
  }
  factory Config.legacy(SharedPreferences prefs) {
    if (!ConfigStore._legacyKeys.any(prefs.containsKey)) return const Config();
    final login = prefs.getBool('useAuth') ?? false;
    return Config(
      port: parsePort(prefs.getString('port') ?? '') ?? 8080,
      readOnly: !login,
      users: [
        if (login)
          Account(
            prefs.getString('username') ?? '',
            prefs.getString('password') ?? '',
          ),
      ],
    );
  }
}

class ConfigStore {
  static const _legacyKeys = [
    'password',
    'username',
    'useAuth',
    'port',
    'initNetwork',
  ];
  static const _storage = MethodChannel('sharer/config');
  Future<void> save(Config config) =>
      _storage.invokeMethod<void>('save', jsonEncode(config));
  Future<Config> load(SharedPreferences prefs) async {
    final raw = await _storage.invokeMethod<String>('load');
    final config = raw == null ? Config.legacy(prefs) : Config.decode(raw);
    if (raw == null) await save(config);
    for (final key in _legacyKeys) {
      if (prefs.containsKey(key)) await prefs.remove(key);
    }
    return config;
  }
}
