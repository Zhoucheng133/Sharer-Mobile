import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  const Config({this.port = 8080, this.readOnly = true, this.users = const []});
  final int port;
  final bool readOnly;
  final List<Account> users;
  static int? parsePort(String value) {
    final number = int.tryParse(value.trim(), radix: 10);
    return number != null && number >= 1024 && number <= 65535 ? number : null;
  }

  Config copyWith({int? port, bool? readOnly, List<Account>? users}) => Config(
    port: port ?? this.port,
    readOnly: readOnly ?? this.readOnly,
    users: users ?? this.users,
  );
  Map<String, Object> toJson() => {
    'port': port,
    'readonly': readOnly,
    'users': users,
  };
  factory Config.decode(String value) {
    final data = jsonDecode(value) as Map<String, dynamic>;
    return Config(
      port: data['port'],
      readOnly: data['readonly'],
      users: [for (final item in data['users']) Account.fromJson(item)],
    );
  }
  factory Config.legacy(SharedPreferences prefs) {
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
  static const _storage = MethodChannel('sharer/config');
  Future<void> save(Config config) =>
      _storage.invokeMethod<void>('save', jsonEncode(config));
  Future<Config> load(SharedPreferences prefs) async {
    final raw = await _storage.invokeMethod<String>('load');
    final config = raw == null ? Config.legacy(prefs) : Config.decode(raw);
    if (raw == null) await save(config);
    for (final key in [
      'password',
      'username',
      'useAuth',
      'port',
      'initNetwork',
    ]) {
      if (prefs.containsKey(key)) await prefs.remove(key);
    }
    return config;
  }
}
