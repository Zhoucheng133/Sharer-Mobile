import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharer_mobile/data/files.dart';

void main() {
  late Directory temp;
  late Library library;
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('sharer-test');
    library = Library((await temp.createTemp('files')).path);
  });
  tearDown(() async {
    await temp.delete(recursive: true);
  });

  test('only accepts individual file names', () async {
    for (final bad in [
      '',
      '..',
      '.',
      '/absolute',
      '../secret',
      'A/B',
      r'A\B',
      'a\x00b',
    ]) {
      await expectLater(
        library.mkdir(library.root, bad),
        throwsA(FileProblem.invalid),
      );
    }
    await library.mkdir(library.root, '照片 📸');
    expect((await library.list(library.root)).single.name, '照片 📸');
  });
  test(
    'skips symlinks and prevents access through a linked directory',
    () async {
      final link = await Link('${library.root}/link').create(temp.path);
      expect(await library.list(library.root), isEmpty);
      await expectLater(
        library.mkdir(link.path, 'outside'),
        throwsA(FileProblem.missing),
      );
      await expectLater(library.list(temp.path), throwsA(FileProblem.invalid));
    },
  );
  test('copies recursively, moves and deletes, preserving conflicts', () async {
    final root = library.root;
    await library.mkdir(root, 'A');
    final a = (await library.list(root)).single;
    final source = await File(
      '${temp.path}/file.txt',
    ).writeAsString('original');
    await library.import(source.path, a.path, 'file.txt');
    await source.writeAsString('changed');
    await expectLater(
      library.import(source.path, a.path, 'file.txt'),
      throwsA(FileProblem.exists),
    );
    await expectLater(
      library.transfer([a], a.path, move: false),
      throwsA(FileProblem.recursive),
    );
    await library.mkdir(root, 'B');
    await library.transfer([a], '$root/B', move: false);
    expect(await File('$root/B/A/file.txt').readAsString(), 'original');
    await expectLater(
      library.transfer([a], '$root/B', move: true),
      throwsA(FileProblem.exists),
    );
    await library.rename(a, 'C');
    final c = (await library.list(root)).firstWhere((e) => e.name == 'C');
    await library.transfer([c], '$root/B', move: true);
    expect(await File('$root/B/C/file.txt').readAsString(), 'original');
    await library.remove(await library.list(root));
    expect(await library.list(root), isEmpty);
  });
}
