import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path/path.dart' as p;
import '../data/config.dart';
import '../data/controller.dart';
import '../data/files.dart';
import '../data/server.dart';
import 'common.dart';
import 'strings.dart';

class Settings extends StatelessWidget {
  const Settings(this.model, {super.key});
  final Controller model;

  Future<void> editServices(BuildContext context) async {
    final t = context.t;
    final index = await choose(context, t.services, [
      (Icons.language_rounded, t.serviceName(Services.web)),
      (Icons.dns_outlined, t.serviceName(Services.dav)),
      (Icons.layers_outlined, t.serviceName(Services.both)),
    ], selected: model.config.services.index);
    if (index == null) return;
    final services = Services.values[index];
    if (model.config.users.any((u) => !services.supportsUsername(u.name))) {
      throw ServerError.davUsername;
    }
    await model.change(model.config.copyWith(services: services));
  }

  Future<void> editPort(BuildContext context) async {
    final t = context.t;
    final port = await prompt(
      context,
      t.port,
      model.config.port.toString(),
      (s) => Config.parsePort(s) == null
          ? t('Enter 1024–65535', '请输入 1024–65535', '請輸入 1024–65535')
          : null,
      number: true,
    );
    if (port != null) {
      await model.change(
        model.config.copyWith(port: int.parse(port, radix: 10)),
      );
    }
  }

  Future<void> editUser(BuildContext context, [int? index]) async {
    final users = [...model.config.users];
    final result = await showDialog<Account>(
      context: context,
      builder: (_) => AccountDialog(model, index),
    );
    if (result == null) return;
    if (index == null) {
      users.add(result);
    } else {
      users[index] = result;
    }
    await model.change(model.config.copyWith(users: users));
  }

  Future<void> remove(BuildContext context, int index) async {
    final t = context.t;
    final users = [...model.config.users];
    if (!await confirm(
      context,
      t.delete,
      users.length == 1
          ? t(
              'Removing the last account enables anonymous access. Read only will be turned on.',
              '删除最后一个账号后，将允许匿名访问并开启全局只读。',
              '刪除最後一個帳號後，將允許匿名存取並開啟全部唯讀。',
            )
          : users[index].name,
      t.delete,
    )) {
      return;
    }
    users.removeAt(index);
    await model.change(
      model.config.copyWith(
        users: users,
        readOnly: users.isEmpty ? true : null,
      ),
    );
  }

  Future<void> about(BuildContext context) async {
    final info = await PackageInfo.fromPlatform();
    if (!context.mounted) return;
    showAboutDialog(
      context: context,
      applicationIcon: Image.asset('assets/icon.png', width: 50),
      applicationName: 'Sharer',
      applicationVersion: info.version,
      children: [
        TextButton.icon(
          onPressed: () => launchUrl(
            Uri.parse('https://github.com/Zhoucheng133/Sharer-Mobile'),
          ),
          icon: const Icon(Icons.open_in_new),
          label: const Text('GitHub · Sharer Mobile'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final config = model.config;
    final locked = model.locked;
    final themes = [
      (Icons.contrast_rounded, t.system),
      (Icons.light_mode_rounded, t('Light', '浅色', '淺色')),
      (Icons.dark_mode_rounded, t('Dark', '深色', '深色')),
    ];
    final (themeIcon, themeName) = themes[model.theme.index];
    final langs = [t.system, ...languages];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.settings,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            IconButton(
              tooltip: t.about,
              icon: const Icon(Icons.info_outline_rounded),
              onPressed: () => attempt(context, () => about(context)),
            ),
          ],
        ),
        Section(t.access),
        if (model.online)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              t.restricted,
              style: TextStyle(color: context.colors.primary),
            ),
          ),
        Panel(
          children: [
            Tile(
              Icons.wifi_tethering_rounded,
              t.services,
              detail: t.serviceName(config.services),
              onTap: locked
                  ? null
                  : () => attempt(context, () => editServices(context)),
            ),
            if (config.services == Services.dav) ...[
              const Divider(height: 1, indent: 72),
              Tile(
                Icons.link_rounded,
                t.davAtRoot,
                trailing: Switch.adaptive(
                  value: config.davAtRoot,
                  onChanged: locked
                      ? null
                      : (v) => attempt(
                          context,
                          () => model.change(config.copyWith(davAtRoot: v)),
                        ),
                ),
              ),
            ],
            const Divider(height: 1, indent: 72),
            Tile(
              Icons.router_outlined,
              t.port,
              detail: '${config.port}',
              onTap: locked
                  ? null
                  : () => attempt(context, () => editPort(context)),
            ),
            const Divider(height: 1, indent: 72),
            Tile(
              Icons.shield_outlined,
              t.force,
              detail: config.readOnly
                  ? t('Viewing and downloads only', '仅允许浏览和下载', '只允許瀏覽和下載')
                  : config.users.isEmpty
                  ? t.writable
                  : t('Use account permissions', '遵循各账号的权限', '遵循各帳號的權限'),
              trailing: Switch.adaptive(
                value: config.readOnly,
                onChanged: locked
                    ? null
                    : (v) => attempt(
                        context,
                        () => model.change(config.copyWith(readOnly: v)),
                      ),
              ),
            ),
          ],
        ),
        Section(t.accounts),
        Panel(
          children: [
            if (config.users.isEmpty)
              Tile(
                Icons.groups_outlined,
                t('Anonymous access', '匿名访问', '匿名存取'),
                detail: t.guest,
              ),
            for (final (i, user) in config.users.indexed)
              Tile(
                Icons.person_outline_rounded,
                user.name.isEmpty ? t.username : user.name,
                detail:
                    '${config.readOnly || user.readOnly ? t.readOnly : t.write} · ${user.root.isEmpty ? t.root : user.root}',
                onTap: locked
                    ? null
                    : () => attempt(context, () => editUser(context, i)),
                trailing: IconButton(
                  tooltip: t.delete,
                  onPressed: locked
                      ? null
                      : () => attempt(context, () => remove(context, i)),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.all(4),
              child: TextButton.icon(
                onPressed: locked
                    ? null
                    : () => attempt(context, () => editUser(context)),
                icon: const Icon(Icons.add),
                label: Text(t('Add account', '添加账号', '新增帳號')),
              ),
            ),
          ],
        ),
        if (config.users.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 9, 6, 0),
            child: Text(
              t(
                'Adding an account requires all visitors to sign in.',
                '添加账号后，所有访客都需要登录。',
                '新增帳號後，所有訪客都需要登入。',
              ),
              style: TextStyle(color: context.muted, fontSize: 13),
            ),
          ),
        Section(t('Preferences', '偏好设置', '偏好設定')),
        Panel(
          children: [
            Tile(
              Icons.translate_rounded,
              t.language,
              detail:
                  languages.elementAtOrNull(
                    model.language ?? languages.length,
                  ) ??
                  t.system,
              onTap: () async {
                final index = await choose(context, t.language, [
                  for (final l in langs) (Icons.language, l),
                ], selected: (model.language ?? -1) + 1);
                if (index != null) {
                  model.setLanguage(index == 0 ? null : index - 1);
                }
              },
            ),
            const Divider(height: 1, indent: 72),
            Tile(
              themeIcon,
              t.appearance,
              detail: themeName,
              onTap: () async {
                final index = await choose(
                  context,
                  t.appearance,
                  themes,
                  selected: model.theme.index,
                );
                if (index != null) model.setTheme(ThemeMode.values[index]);
              },
            ),
          ],
        ),
      ],
    );
  }
}

class AccountDialog extends StatefulWidget {
  const AccountDialog(this.model, this.index, {super.key});
  final Controller model;
  final int? index;
  @override
  State<AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<AccountDialog> {
  late final Account original = widget.index == null
      ? const Account('', '')
      : widget.model.config.users[widget.index!];
  late String name = original.name,
      password = original.password,
      root = original.root;
  late bool readOnly = original.readOnly;
  bool hidden = true;
  String? error;

  Future<void> save() async {
    final t = context.t;
    final login = name.trim();
    final folder = root.trim();
    final model = widget.model;
    if (login.isEmpty ||
        password.isEmpty ||
        model.config.users.indexed.any(
          (pair) => pair.$1 != widget.index && pair.$2.name == login,
        )) {
      setState(() => error = t.problem(ServerError.account));
      return;
    }
    if (!model.config.services.supportsUsername(login)) {
      setState(() => error = t.problem(ServerError.davUsername));
      return;
    }
    if (folder.isNotEmpty) {
      try {
        if (!folder.split('/').every(Library.validName)) {
          throw FileProblem.invalid;
        }
        await model.library.checkDirectory(p.join(model.library.root, folder));
      } catch (_) {
        if (mounted) setState(() => error = t.problem(ServerError.root));
        return;
      }
    }
    if (mounted) {
      Navigator.pop(
        context,
        Account(login, password, readOnly: readOnly, root: folder),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return AlertDialog(
      title: Text(
        widget.index == null
            ? t('Add account', '添加账号', '新增帳號')
            : t('Edit account', '编辑账号', '編輯帳號'),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
            TextFormField(
              initialValue: name,
              onChanged: (s) => name = s,
              decoration: InputDecoration(labelText: t.username),
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: password,
              onChanged: (s) => password = s,
              obscureText: hidden,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: t.password,
                suffixIcon: IconButton(
                  onPressed: () => setState(() => hidden = !hidden),
                  icon: Icon(
                    hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: root,
              onChanged: (s) => root = s,
              decoration: InputDecoration(
                labelText: t.folder,
                hintText: 'Photos/2026',
                helperMaxLines: 3,
                helperText: t(
                  'Existing subfolder, or leave blank for all files.',
                  '填写已有子目录，留空则共享全部文件。',
                  '填入現有子目錄，留空則共享全部檔案。',
                ),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t.readOnly),
              value: readOnly,
              onChanged: (v) => setState(() => readOnly = v),
            ),
            if (widget.model.config.readOnly)
              Text(
                t(
                  'Global read only takes priority.',
                  '全局只读优先于此设置。',
                  '全部唯讀優先於此設定。',
                ),
                style: TextStyle(color: context.muted, fontSize: 13),
              ),
            if (error != null)
              Text(error!, style: TextStyle(color: context.colors.error)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.cancel),
        ),
        FilledButton(onPressed: save, child: Text(t.save)),
      ],
    );
  }
}
