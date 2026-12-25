import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import '../data/files.dart';
import 'common.dart';
import 'strings.dart';

enum Sort { name, date, size }

class FilesView extends StatefulWidget {
  const FilesView(this.library, {super.key, required this.active});
  final Library library;
  final bool active;
  @override
  State<FilesView> createState() => _FilesViewState();
}

class _FilesViewState extends State<FilesView> {
  Library get library => widget.library;
  late String dir = library.root;
  List<Entry> items = [], clipboard = [];
  final selected = <String>{};
  final search = TextEditingController();
  Sort sort = Sort.name;
  bool move = false, busy = false, loading = true;
  String? failure;
  int generation = 0;
  StreamSubscription<FileSystemEvent>? watcher;
  Timer? debounce;

  @override
  void initState() {
    super.initState();
    if (widget.active) refresh();
  }

  @override
  void didUpdateWidget(FilesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      if (widget.active) {
        refresh();
      } else {
        watcher?.cancel();
        watcher = null;
      }
    }
  }

  @override
  void dispose() {
    watcher?.cancel();
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> refresh([String? next]) async {
    final token = ++generation;
    final target = next ?? dir;
    if (next != null) {
      debounce?.cancel();
      search.clear();
      setState(() {
        selected.clear();
        loading = true;
      });
    }
    try {
      final list = await library.list(target);
      if (!mounted || token != generation) return;
      if (target != dir || watcher == null) {
        watcher?.cancel();
        if (widget.active && FileSystemEntity.isWatchSupported) {
          watcher = Directory(target).watch().listen(
            (_) {
              debounce?.cancel();
              debounce = Timer(const Duration(milliseconds: 350), () {
                if (mounted && !busy && !loading && widget.active) refresh();
              });
            },
            onError: (_) {
              watcher = null;
            },
          );
        }
      }
      setState(() {
        dir = target;
        items = list;
        failure = null;
        loading = false;
        selected.retainAll(list.map((e) => e.path).toSet());
      });
    } catch (e) {
      if (!mounted || token != generation) return;
      if (target != library.root) {
        await refresh(library.root);
        return;
      }
      setState(() {
        failure = context.t.problem(e);
        loading = false;
      });
    }
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await attempt(context, action);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        await refresh();
      }
    }
  }

  Future<void> add() async {
    final t = context.t;
    final choice = await choose(context, t.add, [
      (Icons.file_open_outlined, t('Import files', '从文件导入', '從檔案匯入')),
      (Icons.photo_library_outlined, t('Choose photos', '从相册导入', '從相簿匯入')),
      (Icons.create_new_folder_outlined, t.create),
    ]);
    if (!mounted || choice == null) return;
    final destination = dir;
    await perform(() async {
      if (choice == 2) {
        final name = await prompt(context, t.create, '', validate);
        if (name != null) await library.mkdir(destination, name);
        return;
      }
      final files = choice == 0
          ? (await FilePicker.pickFiles(allowMultiple: true))?.xFiles ??
                <XFile>[]
          : await ImagePicker().pickMultiImage();
      int failed = 0;
      for (final file in files) {
        try {
          await library.import(file.path, destination, file.name);
        } catch (_) {
          failed++;
        }
      }
      if (failed > 0 && mounted) {
        toast(
          context,
          t(
            '$failed skipped. Check names and free space.',
            '跳过 $failed 项，请检查重名和剩余空间。',
            '略過 $failed 項，請檢查重名和可用空間。',
          ),
        );
      }
    });
  }

  String? validate(String value) =>
      Library.validName(value) ? null : context.t.problem(FileProblem.invalid);
  void toggle(Entry item) => setState(() {
    if (!selected.add(item.path)) selected.remove(item.path);
  });

  Future<void> options(List<Entry> list) async {
    final t = context.t;
    final single = list.length == 1;
    final choice = await choose(
      context,
      single ? list.first.name : count(t, list.length),
      [
        (Icons.copy_rounded, t.copy),
        (Icons.drive_file_move_outline, t.move),
        (Icons.delete_outline, t.delete),
        if (single) (Icons.edit_outlined, t.rename),
        if (list.every((e) => !e.folder)) (Icons.ios_share_rounded, t.share),
      ],
    );
    if (!mounted || choice == null) return;
    if (choice <= 1) {
      setState(() {
        clipboard = list;
        move = choice == 1;
        selected.clear();
      });
      return;
    }
    await perform(() async {
      if (choice == 2) {
        if (!await confirm(
          context,
          t.delete,
          list.map((e) => e.name).join('\n'),
          t.delete,
        )) {
          return;
        }
        await library.remove(list);
      } else if (single && choice == 3) {
        final name = await prompt(context, t.rename, list.first.name, validate);
        if (name != null) await library.rename(list.first, name);
      } else {
        await SharePlus.instance.share(
          ShareParams(files: [for (final item in list) XFile(item.path)]),
        );
      }
      selected.clear();
    });
  }

  void back() {
    if (busy) return;
    if (selected.isNotEmpty) {
      setState(selected.clear);
    } else if (search.text.isNotEmpty) {
      setState(search.clear);
    } else if (dir != library.root) {
      refresh(p.dirname(dir));
    } else if (clipboard.isNotEmpty) {
      setState(() => clipboard = []);
    }
  }

  String count(Strings t, int n) => t('$n selected', '已选 $n 项', '已選 $n 項');
  List<Entry> visible() {
    final query = search.text.toLowerCase();
    final list = items
        .where((e) => e.name.toLowerCase().contains(query))
        .toList();
    list.sort((a, b) {
      if (a.folder != b.folder) return a.folder ? -1 : 1;
      final order = switch (sort) {
        Sort.name => 0,
        Sort.date => b.modified.compareTo(a.modified),
        Sort.size => a.folder ? 0 : b.size.compareTo(a.size),
      };
      return order != 0
          ? order
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final list = visible();
    final selecting = selected.isNotEmpty;
    final pasting = clipboard.isNotEmpty;
    final parts = dir == library.root
        ? <String>[]
        : p.split(p.relative(dir, from: library.root));
    final labels = [
      t('Name', '名称', '名稱'),
      t('Newest', '最新修改', '最近修改'),
      t('Size', '大小', '大小'),
    ];
    return PopScope(
      canPop:
          !widget.active ||
          !(busy ||
              selecting ||
              pasting ||
              parts.isNotEmpty ||
              search.text.isNotEmpty),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.active) back();
      },
      child: AbsorbPointer(
        absorbing: busy,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Row(
                children: [
                  if (selecting || parts.isNotEmpty)
                    IconButton(
                      onPressed: selecting
                          ? () => setState(selected.clear)
                          : () => refresh(p.dirname(dir)),
                      icon: Icon(
                        selecting ? Icons.close : Icons.arrow_back_rounded,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      selecting ? count(t, selected.length) : t.files,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  if (selecting) ...[
                    IconButton(
                      icon: const Icon(Icons.select_all_rounded),
                      onPressed: () => setState(
                        () => selected.addAll(list.map((e) => e.path)),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.more_horiz),
                      onPressed: () => options(
                        items.where((e) => selected.contains(e.path)).toList(),
                      ),
                    ),
                  ] else
                    FilledButton.icon(
                      onPressed: add,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(t.add),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: t('Search this folder', '搜索当前文件夹', '搜尋目前資料夾'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(search.clear),
                        ),
                  filled: true,
                  fillColor: context.colors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Row(
                          children: [
                            for (int i = 0; i <= parts.length; i++) ...[
                              if (i > 0)
                                const Icon(Icons.chevron_right, size: 17),
                              TextButton(
                                onPressed: () => refresh(
                                  p.joinAll([library.root, ...parts.take(i)]),
                                ),
                                child: Text(i == 0 ? t.root : parts[i - 1]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.sort_rounded, size: 19),
                    label: Text(labels[sort.index]),
                    onPressed: () async {
                      final choice =
                          await choose(context, t('Sort by', '排序方式', '排序方式'), [
                            (Icons.sort_by_alpha, labels[0]),
                            (Icons.schedule, labels[1]),
                            (Icons.data_usage, labels[2]),
                          ], selected: sort.index);
                      if (choice != null && mounted) {
                        setState(() => sort = Sort.values[choice]);
                      }
                    },
                  ),
                ],
              ),
            ),
            if (widget.active && (busy || loading))
              const LinearProgressIndicator(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: refresh,
                child: ListView.builder(
                  key: ValueKey(dir),
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  itemCount: list.isEmpty ? 1 : list.length,
                  itemBuilder: (context, index) {
                    if (list.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 60),
                        child: Column(
                          children: [
                            Icon(
                              search.text.isEmpty
                                  ? Icons.folder_open_rounded
                                  : Icons.search_off_rounded,
                              size: 80,
                              color: context.colors.primary.withValues(
                                alpha: .5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              failure ??
                                  (search.text.isEmpty
                                      ? t(
                                          'This folder is empty',
                                          '文件夹为空',
                                          '資料夾是空的',
                                        )
                                      : t('No matches', '没有匹配的文件', '找不到相符的檔案')),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (search.text.isEmpty)
                              TextButton(
                                onPressed: failure == null ? add : refresh,
                                child: Text(
                                  failure == null ? t.add : t.refresh,
                                ),
                              ),
                          ],
                        ),
                      );
                    }
                    final item = list[index];
                    final checked = selected.contains(item.path);
                    final date = MaterialLocalizations.of(
                      context,
                    ).formatMediumDate(item.modified);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Material(
                        color: checked
                            ? context.colors.primaryContainer
                            : context.colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          contentPadding: const EdgeInsets.only(
                            left: 14,
                            right: 4,
                          ),
                          minTileHeight: 72,
                          leading: selecting
                              ? Checkbox(
                                  value: checked,
                                  onChanged: (_) => toggle(item),
                                )
                              : FileIcon(item),
                          title: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Text(
                            '${item.folder ? t.folder : sizeLabel(item.size)}  ·  $date',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.muted,
                            ),
                          ),
                          trailing: selecting || pasting
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.more_horiz_rounded),
                                  onPressed: () => options([item]),
                                ),
                          onLongPress: pasting ? null : () => toggle(item),
                          onTap: () {
                            if (selecting) {
                              toggle(item);
                            } else if (item.folder) {
                              refresh(item.path);
                            } else {
                              attempt(context, () async {
                                final result = await OpenFile.open(item.path);
                                if (result.type != ResultType.done &&
                                    context.mounted) {
                                  toast(
                                    context,
                                    t(
                                      'No app could open this file.',
                                      '没有可打开此文件的应用。',
                                      '沒有可開啟此檔案的應用程式。',
                                    ),
                                  );
                                }
                              });
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (pasting)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () => setState(() => clipboard = []),
                      child: Text(t.cancel),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () => perform(() async {
                        await library.transfer(clipboard, dir, move: move);
                        clipboard = [];
                      }),
                      child: Text(
                        '${move ? t("Move here", "移动到此处", "移動到這裡") : t("Copy here", "复制到此处", "複製到這裡")} (${clipboard.length})',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FileIcon extends StatelessWidget {
  const FileIcon(this.item, {super.key});
  final Entry item;
  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (item.kind) {
      Kind.folder => (Icons.folder_rounded, const Color(0xffefa733)),
      Kind.photo => (Icons.image_rounded, const Color(0xff239e88)),
      Kind.video => (Icons.movie_rounded, const Color(0xff795ada)),
      Kind.music => (Icons.music_note_rounded, const Color(0xffdb528c)),
      Kind.archive => (Icons.folder_zip_rounded, const Color(0xffae724d)),
      Kind.pdf => (Icons.picture_as_pdf_rounded, const Color(0xffdc5857)),
      Kind.document => (Icons.description_rounded, const Color(0xff477ae0)),
      Kind.other => (Icons.insert_drive_file_rounded, context.muted),
    };
    final glyph = Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: color, size: 26),
    );
    if (item.kind != Kind.photo) return glyph;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        File(item.path),
        width: 46,
        height: 46,
        fit: BoxFit.cover,
        cacheWidth: 150,
        errorBuilder: (_, _, _) => glyph,
      ),
    );
  }
}
