import 'package:flutter/material.dart';
import 'strings.dart';

extension Palette on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  Color get muted => colors.onSurfaceVariant;
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
}

Future<void> attempt(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) toast(context, context.t.problem(e));
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: BorderSide(
        color: context.colors.outlineVariant.withValues(alpha: 0.45),
      ),
    ),
    child: Column(mainAxisSize: MainAxisSize.min, children: children),
  );
}

class Section extends StatelessWidget {
  const Section(this.title, {super.key, this.action});
  final String title;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 0, 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        ?action,
      ],
    ),
  );
}

class Tile extends StatelessWidget {
  const Tile(
    this.icon,
    this.title, {
    super.key,
    this.detail,
    this.onTap,
    this.trailing,
    this.tint,
  });
  final IconData icon;
  final String title;
  final String? detail;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? tint;
  @override
  Widget build(BuildContext context) {
    final color = tint ?? context.colors.primary;
    return ListTile(
      minTileHeight: 68,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      subtitle: detail == null
          ? null
          : Text(detail!, style: TextStyle(color: context.muted, fontSize: 13)),
      trailing:
          trailing ??
          (onTap == null
              ? null
              : Icon(Icons.chevron_right_rounded, color: context.muted)),
      onTap: onTap,
    );
  }
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String body,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<String?> prompt(
  BuildContext context,
  String title,
  String initial,
  String? Function(String) validate, {
  bool number = false,
}) async {
  final form = GlobalKey<FormState>();
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (context) {
      void save() {
        if (form.currentState!.validate()) Navigator.pop(context, value.trim());
      }

      return AlertDialog(
        title: Text(title),
        content: Form(
          key: form,
          child: TextFormField(
            autofocus: true,
            initialValue: initial,
            keyboardType: number ? TextInputType.number : TextInputType.text,
            decoration: const InputDecoration(errorMaxLines: 3),
            validator: (s) => validate(s!.trim()),
            onChanged: (s) => value = s,
            onFieldSubmitted: (_) => save(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t.cancel),
          ),
          FilledButton(onPressed: save, child: Text(context.t.save)),
        ],
      );
    },
  );
}

typedef Choice = (IconData, String);
Future<int?> choose(
  BuildContext context,
  String title,
  List<Choice> options, {
  int? selected,
}) => showModalBottomSheet<int>(
  context: context,
  showDragHandle: true,
  useSafeArea: true,
  builder: (context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        for (final (i, item) in options.indexed)
          ListTile(
            leading: Icon(item.$1),
            title: Text(item.$2),
            selected: i == selected,
            trailing: i == selected ? const Icon(Icons.check_rounded) : null,
            onTap: () => Navigator.pop(context, i),
          ),
      ],
    ),
  ),
);
