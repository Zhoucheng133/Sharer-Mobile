import 'package:flutter/material.dart';

import '../data/config.dart';
import 'beacon.dart';
import 'strings.dart';

class SharingCard extends StatelessWidget {
  const SharingCard({
    super.key,
    required this.online,
    required this.services,
    required this.onToggle,
  });

  final bool online;
  final Services services;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final color = online ? const Color(0xff8bffca) : const Color(0xffd6c8f4);
    final headline = online
        ? t('Sharing is on', '正在共享', '正在共享')
        : t('Ready to share', '准备共享', '準備共享');
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x30613aae),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: online ? 1.0 : 0.0),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 800),
                curve: Curves.easeInOutCubic,
                builder: (_, progress, _) =>
                    CustomPaint(painter: Beacon(progress)),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Container(
              constraints: const BoxConstraints(minHeight: 216),
              padding: const EdgeInsets.fromLTRB(22, 23, 0, 24),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: .61,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AnimatedContainer(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                            boxShadow: online
                                ? [
                                    BoxShadow(
                                      color: color.withAlpha(90),
                                      blurRadius: 7,
                                      spreadRadius: 1,
                                    ),
                                  ]
                                : [],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            t.serviceName(services),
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
                      onPressed: onToggle,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xff55329c),
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: AnimatedSwitcher(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 300),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: animation,
                            child: child,
                          ),
                        ),
                        child: Icon(
                          online
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                          key: ValueKey(online),
                          size: 23,
                        ),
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
        ],
      ),
    );
  }
}
