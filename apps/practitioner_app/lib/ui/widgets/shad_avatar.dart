import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'shad_theme.dart';

class ShadAvatar extends StatelessWidget {
  final String? imageUrl;
  final String initials;
  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const ShadAvatar({
    super.key,
    this.imageUrl,
    required this.initials,
    this.size = 36,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final bg = backgroundColor ?? s.accent.withValues(alpha: 0.14);
    final fg = foregroundColor ?? s.accent;
    final hasUrl = imageUrl != null && imageUrl!.isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(color: s.border),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasUrl
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              placeholder: (ctx, url) => Text(
                initials,
                style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w700, color: fg),
              ),
              errorWidget: (ctx, url, err) => Text(
                initials,
                style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w700, color: fg),
              ),
            )
          : Text(
              initials,
              style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w700, color: fg),
            ),
    );
  }
}
