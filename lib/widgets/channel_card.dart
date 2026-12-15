import 'package:flutter/material.dart';
import '../models/channel.dart';

class ChannelCard extends StatelessWidget {
  final Channel channel;
  final bool autofocus;
  final VoidCallback onTap;

  const ChannelCard({
    super.key,
    required this.channel,
    required this.onTap,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: autofocus,
      child: Builder(builder: (context) {
        final focused = Focus.of(context).hasFocus;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: focused ? const Color(0xFF2A1F0A) : const Color(0xFF171717),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: focused ? const Color(0xFFE0A84A) : const Color(0xFF2A2A2A),
              width: focused ? 2.2 : 1,
            ),
            boxShadow: focused
                ? [BoxShadow(color: const Color(0x55E0A84A), blurRadius: 18, spreadRadius: 1)]
                : [],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: channel.logo != null
                        ? Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Image.network(
                              channel.logo!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const _FallbackIcon(),
                            ),
                          )
                        : const _FallbackIcon(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    channel.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: focused ? Colors.white : const Color(0xFFE6E6E6),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    channel.group,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF9A9A9A), fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _FallbackIcon extends StatelessWidget {
  const _FallbackIcon();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(Icons.live_tv_rounded, size: 44, color: Color(0xFFE0A84A)),
    );
  }
}
