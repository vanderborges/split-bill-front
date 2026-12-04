import 'package:flutter/material.dart';

/// Animação de "pressão/esmagar": enquanto o dedo está no botão ele achata
/// (mais largo e mais baixo) e, ao soltar, volta com um leve pulo. Só
/// muda a aparência: o toque continua com o botão de dentro.
class PressSquash extends StatefulWidget {
  const PressSquash({super.key, required this.child});

  final Widget child;

  @override
  State<PressSquash> createState() => _PressSquashState();
}

class _PressSquashState extends State<PressSquash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: const Duration(milliseconds: 320),
  );
  late final Animation<double> _squash = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
    reverseCurve: Curves.elasticIn,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _release() {
    // Toque rápido: deixa o achatado aparecer antes de voltar.
    if (_controller.isAnimating &&
        _controller.status == AnimationStatus.forward) {
      _controller.forward().then((_) {
        if (mounted) {
          _controller.reverse();
        }
      });
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _controller.forward(),
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedBuilder(
        animation: _squash,
        builder: (context, child) {
          final t = _squash.value;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(1 + 0.08 * t, 1 - 0.14 * t, 1),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }

  @visibleForTesting
  double get value => _controller.value;
}
