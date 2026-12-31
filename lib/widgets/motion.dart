import 'package:flutter/material.dart';

/// Muncul halus: pudar + naik sedikit, dengan jeda [delay].
/// Pakai [Reveal.stagger] untuk daftar agar item muncul berurutan.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = Duration.zero, this.offset = 16, this.duration = const Duration(milliseconds: 420)});

  /// Jeda bertahap untuk item ke-[index] (maks. 8 item pertama).
  Reveal.stagger(int index, {super.key, required this.child, int stepMs = 60, int baseMs = 40, this.offset = 16, this.duration = const Duration(milliseconds: 420)})
      : delay = Duration(milliseconds: baseMs + stepMs * (index.clamp(0, 8)));

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.duration);
  late final _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        child: widget.child,
        builder: (_, child) => Opacity(
          opacity: _a.value,
          child: Transform.translate(offset: Offset(0, widget.offset * (1 - _a.value)), child: child),
        ),
      );
}

/// Bungkus setiap widget di [children] dengan [Reveal.stagger].
/// [keyPrefix] berbeda (mis. filter aktif) membuat animasi diputar ulang.
List<Widget> staggered(List<Widget> children, {int stepMs = 60, int baseMs = 40, String? keyPrefix}) => [
      for (var i = 0; i < children.length; i++)
        Reveal.stagger(i, key: keyPrefix == null ? null : ValueKey('$keyPrefix-$i'), stepMs: stepMs, baseMs: baseMs, child: children[i]),
    ];
