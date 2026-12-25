import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../data/controller.dart';
import '../data/server.dart';
import 'common.dart';
import 'strings.dart';
import 'beacon.dart';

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
    final headline = switch (model.status) {
      Status.idle => t('Ready to share', '准备共享', '準備共享'),
      Status.online => t('Sharing is on', '正在共享', '正在共享'),
      Status.starting => t('Starting…', '正在启动…', '正在啟動…'),
      Status.stopping => t('Stopping…', '正在停止…', '正在停止…'),
    };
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
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: CustomPaint(
              painter: Beacon(online),
              child: Container(
                constraints: const BoxConstraints(minHeight: 216),
                padding: const EdgeInsets.fromLTRB(22, 23, 0, 24),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: .64,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: online
                                  ? const Color(0xff62f6c8)
                                  : const Color(0xffc5d3f5),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              t('Local network', '局域网共享', '區域網路共享'),
                              style: const TextStyle(
                                color: Color(0xffe3ecff),
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          headline,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 29,
                            letterSpacing: -.7,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xff203979),
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                        onPressed: model.busy
                            ? null
                            : () => attempt(context, () => toggle(context)),
                        icon: Icon(
                          online
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                          size: 23,
                        ),
                        label: Text(
                          online ? t.stop : t.start,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
              else
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (online) ...[
                            InkWell(
                              onTap: () => showDialog<void>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  backgroundColor: Colors.white,
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AspectRatio(
                                        aspectRatio: 1,
                                        child: QrImageView(data: url),
                                      ),
                                      Text(
                                        url,
                                        style: const TextStyle(
                                          color: Colors.black,
                                        ),
                                      ),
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
                            ),
                            const SizedBox(width: 14),
                          ] else ...[
                            Icon(
                              Icons.language_rounded,
                              color: context.colors.primary,
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SelectableText(
                                  url,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -.2,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  online
                                      ? t(
                                          'Scan or open in a browser on the same network.',
                                          '同一网络下，扫码或在浏览器中打开。',
                                          '連上相同網路，掃碼或使用瀏覽器開啟。',
                                        )
                                      : t(
                                          'Start sharing to enable this address.',
                                          '开始共享后，可通过此地址访问。',
                                          '開始共享後，即可透過此網址存取。',
                                        ),
                                  style: TextStyle(
                                    color: context.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (online) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: url),
                                  );
                                  if (context.mounted) toast(context, t.copied);
                                },
                                icon: const Icon(Icons.copy_rounded, size: 17),
                                label: Text(t.copy),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => attempt(context, () async {
                                  await SharePlus.instance.share(
                                    ShareParams(text: url),
                                  );
                                }),
                                icon: const Icon(
                                  Icons.ios_share_rounded,
                                  size: 18,
                                ),
                                label: Text(t.share),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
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
