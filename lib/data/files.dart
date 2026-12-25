import 'dart:io';
import 'package:path/path.dart' as p;

enum FileProblem { invalid, exists, recursive, missing }

enum Kind { folder, photo, video, music, document, pdf, archive, other }

Kind kindOf(String name) => switch (p.extension(name).toLowerCase()) {
  '.jpg' ||
  '.jpeg' ||
  '.png' ||
  '.gif' ||
  '.webp' ||
  '.heic' ||
  '.bmp' => Kind.photo,
  '.mp4' || '.mov' || '.mkv' || '.avi' || '.webm' => Kind.video,
  '.mp3' || '.wav' || '.ogg' || '.flac' || '.m4a' => Kind.music,
  '.pdf' => Kind.pdf,
  '.txt' ||
  '.md' ||
  '.docx' ||
  '.doc' ||
  '.xlsx' ||
  '.pptx' ||
  '.csv' => Kind.document,
  '.zip' || '.rar' || '.7z' || '.gz' || '.tar' => Kind.archive,
  _ => Kind.other,
};

class Entry {
  Entry(this.path, FileStat stat)
    : modified = stat.modified,
      size = stat.size,
      kind = stat.type == FileSystemEntityType.directory
          ? Kind.folder
          : kindOf(path);
  final String path;
  final DateTime modified;
  final int size;
  final Kind kind;
  String get name => p.basename(path);
  bool get folder => kind == Kind.folder;
}

String sizeLabel(int bytes) {
  double n = bytes.toDouble();
  for (final unit in ['B', 'KB', 'MB', 'GB', 'TB']) {
    if (n < 1024 || unit == 'TB') {
      return '${n.toStringAsFixed(unit == 'B' || n >= 100 ? 0 : 1)} $unit';
    }
    n /= 1024;
  }
  return '';
}

class Library {
  Library(this.root);
  final String root;

  static bool validName(String name) =>
      name.trim().isNotEmpty &&
      name != '.' &&
      name != '..' &&
      !name.contains(RegExp(r'[/\\\x00]'));
  Future<void> checkDirectory(String path) async {
    if (path == root) return;
    if (!p.isWithin(root, path) || p.normalize(path) != path) {
      throw FileProblem.invalid;
    }
    var dir = root;
    for (final part in p.split(p.relative(path, from: root))) {
      dir = p.join(dir, part);
      if (await FileSystemEntity.type(dir, followLinks: false) !=
          FileSystemEntityType.directory) {
        throw FileProblem.missing;
      }
    }
  }

  Future<List<Entry>> list(String path) async {
    await checkDirectory(path);
    final items = <Entry>[];
    await for (final entity in Directory(path).list(followLinks: false)) {
      if (entity is Link) continue;
      final stat = await entity.stat();
      if (stat.type == FileSystemEntityType.file ||
          stat.type == FileSystemEntityType.directory) {
        items.add(Entry(entity.path, stat));
      }
    }
    return items;
  }

  Future<String> _target(String dir, String name) async {
    if (!validName(name)) throw FileProblem.invalid;
    await checkDirectory(dir);
    final path = p.join(dir, name);
    if (await FileSystemEntity.type(path, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw FileProblem.exists;
    }
    return path;
  }

  Future<void> mkdir(String dir, String name) async =>
      Directory(await _target(dir, name)).create();

  Future<FileSystemEntity> _source(Entry item) async {
    await checkDirectory(p.dirname(item.path));
    if (!validName(item.name)) throw FileProblem.invalid;
    final type = await FileSystemEntity.type(item.path, followLinks: false);
    if (type !=
        (item.folder
            ? FileSystemEntityType.directory
            : FileSystemEntityType.file)) {
      throw FileProblem.missing;
    }
    return item.folder ? Directory(item.path) : File(item.path);
  }

  Future<void> rename(Entry item, String name) async {
    if (item.name == name) return;
    await (await _source(
      item,
    )).rename(await _target(p.dirname(item.path), name));
  }

  Future<void> remove(List<Entry> items) async {
    for (final item in items) {
      await (await _source(item)).delete(recursive: item.folder);
    }
  }

  Future<void> import(String source, String dir, String name) async {
    final target = await _target(dir, name);
    final file = await File(target).create(exclusive: true);
    try {
      await File(source).openRead().pipe(file.openWrite());
    } catch (_) {
      if (await file.exists()) await file.delete();
      rethrow;
    }
  }

  Future<void> transfer(
    List<Entry> items,
    String dir, {
    required bool move,
  }) async {
    for (final item in items) {
      if (item.folder && (item.path == dir || p.isWithin(item.path, dir))) {
        throw FileProblem.recursive;
      }
      await _source(item);
      await _target(dir, item.name);
    }
    for (final item in items) {
      if (move) {
        await (await _source(item)).rename(await _target(dir, item.name));
      } else if (item.folder) {
        await mkdir(dir, item.name);
        await transfer(
          await list(item.path),
          p.join(dir, item.name),
          move: false,
        );
      } else {
        await import(item.path, dir, item.name);
      }
    }
  }
}
