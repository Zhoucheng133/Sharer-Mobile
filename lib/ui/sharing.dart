import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../data/config.dart';
import '../data/controller.dart';
import '../data/server.dart';
import 'common.dart';
import 'sharing_card.dart';
import 'strings.dart';

class Sharing extends StatelessWidget {
  const Sharing(this.model, this.navigate, {super.key});
  final Controller model;
  final ValueChanged<int> navigate;

  Future<void> toggle(BuildContext context) async {
    final t = context.t;
    if (model.online) return model.stop();
    if (model.config.users.isEmpty && !model.config.readOnly) {
      if (!await confirm(
        context,
        t.guest,
        '${t.writable}\n\n${t.trust}',
        t.start,
      )) {
        return;
      }
    }
    await model.start();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final online = model.online;
    final config = model.config;
    final users = config.users;
    final url = model.url;
    final audience = switch (users.length) {
      0 => t.guest,
      1 => t('1 account', '1 个账号', '1 個帳號'),
      final n => t('$n accounts', '$n 个账号', '$n 個帳號'),
    };
    final permissions =
        config.readOnly || users.isNotEmpty && users.every((u) => u.readOnly)
        ? t.readOnly
        : users.isEmpty
        ? t.write
        : t('Per account', '按账号', '依帳號');
    return RefreshIndicator(
      onRefresh: model.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Row(
            children: [
              Image.asset('assets/icon.png', width: 49, height: 49),
              const SizedBox(width: 10),
              const Text(
                'Sharer',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 26,
                  letterSpacing: -1,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: t.refresh,
                onPressed: model.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SharingCard(
            online: online,
            services: config.services,
            onToggle: model.saving
                ? null
                : () => attempt(context, () => toggle(context)),
          ),
          Section(
            t.address,
            action: model.addresses.length > 1
                ? TextButton(
                    onPressed: () async {
                      final list = model.addresses;
                      final i = await choose(context, t.address, [
                        for (final a in list) (Icons.wifi, a),
                      ], selected: list.indexOf(model.address!));
                      if (i != null) model.select(list[i]);
                    },
                    child: Text(t('Switch', '切换', '切換')),
                  )
                : null,
          ),
          Panel(
            children: [
              if (url == null)
                Tile(
                  Icons.wifi_off_rounded,
                  t.problem(ServerError.noNetwork),
                  onTap: model.refresh,
                )
              else ...[
                if (config.services.hasWeb) _Address(url: url, online: online),
                if (config.services == Services.both)
                  const Divider(height: 1, indent: 16, endIndent: 16),
                if (model.davUrl case final davUrl?)
                  _Address(url: davUrl, online: online, dav: true),
              ],
            ],
          ),
          Section(t('Sharing details', '共享范围', '共享範圍')),
          Panel(
            children: [
              Tile(
                Icons.folder_rounded,
                t.root,
                tint: const Color(0xffdf9024),
                detail: t('Manage files on this phone', '管理本机共享目录', '管理本機共享目錄'),
                onTap: () => navigate(1),
              ),
              const Divider(height: 1, indent: 72),
              Tile(
                Icons.shield_outlined,
                t.access,
                detail: '$audience · $permissions',
                onTap: () => navigate(2),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            t.trust,
            style: TextStyle(color: context.muted, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Address extends StatelessWidget {
  const _Address({required this.url, required this.online, this.dav = false});

  final String url;
  final bool online;
  final bool dav;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final hint = !online
        ? t(
            'Start sharing to enable this address.',
            '开始共享后，可通过此地址访问。',
            '開始共享後，即可透過此網址存取。',
          )
        : dav
        ? t(
            'Connect using a WebDAV client.',
            '请用 WebDAV 客户端连接。',
            '請使用 WebDAV 用戶端連線。',
          )
        : t(
            'Scan or open in a browser on the same network.',
            '同一网络下，扫码或在浏览器中打开。',
            '連上相同網路，掃碼或使用瀏覽器開啟。',
          );
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                dav ? Icons.dns_outlined : Icons.language_rounded,
                color: context.colors.primary,
                size: 17,
              ),
              const SizedBox(width: 6),
              Text(
                t.serviceName(dav ? Services.dav : Services.web),
                style: TextStyle(
                  color: context.colors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SelectableText(
            url,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -.2,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (online) ...[_qr(context), const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hint,
                      style: TextStyle(color: context.muted, fontSize: 13),
                    ),
                    if (online) ...[
                      const SizedBox(height: 4),
                      _actions(context),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qr(BuildContext context) => InkWell(
    onTap: () => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(aspectRatio: 1, child: QrImageView(data: url)),
            Text(url, style: const TextStyle(color: Colors.black)),
          ],
        ),
      ),
    ),
    child: QrImageView(
      data: url,
      size: 84,
      backgroundColor: Colors.white,
      padding: const EdgeInsets.all(6),
    ),
  );

  Widget _actions(BuildContext context) {
    final t = context.t;
    return Row(
      children: [
        Expanded(
          child: FilledButton.tonal(
            style: FilledButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (context.mounted) toast(context, t.copied);
            },
            child: Text(t.copy),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => attempt(context, () async {
              await SharePlus.instance.share(ShareParams(text: url));
            }),
            child: Text(t.share),
          ),
        ),
      ],
    );
  }
}
