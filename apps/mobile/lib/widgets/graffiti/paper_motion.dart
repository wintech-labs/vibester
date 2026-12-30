import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/widgets/graffiti/torn_edge.dart';

/// Recorta um trecho de [parent], em milissegundos, para escalonar entradas
/// que dividem o mesmo controller.
Animation<double> paperBeat(
  AnimationController parent, {
  required int start,
  required int length,
}) {
  final total = parent.duration!.inMilliseconds;
  return parent.drive(
    CurveTween(
      curve: Interval(
        (start / total).clamp(0.0, 1.0),
        ((start + length) / total).clamp(0.0, 1.0),
      ),
    ),
  );
}

/// **Colar.** O papel encosta primeiro pelo lado da [hinge], deita sobre o
/// muro e recebe uma passada de mão: cede um pouco e assenta.
class PasteIn extends StatelessWidget {
  /// De 0 a 1, linear: a curva é daqui.
  final Animation<double> animation;

  /// O lado que encosta primeiro: topo, esquerda ou direita.
  final Alignment hinge;

  /// Giro com que o papel chega, em radianos.
  final double turn;

  final Widget child;

  const PasteIn({
    super.key,
    required this.animation,
    required this.child,
    this.hinge = Alignment.topCenter,
    this.turn = 0,
  });

  static const _lift = 0.95;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: RepaintBoundary(child: child),
      builder: (context, child) {
        final v = animation.value;
        final open = 1 - Curves.easeOutCubic.transform(v);
        // A mão alisando o papel, no fim: um seno que volta a zero.
        final press = v > 0.55 ? math.sin((v - 0.55) / 0.45 * math.pi) : 0.0;
        final scale = 1 + 0.12 * open - 0.022 * press;

        final matrix = Matrix4.identity();
        if (open > 0) {
          matrix.setEntry(3, 2, 0.0011);
          if (hinge.x == 0) {
            matrix.rotateX(-_lift * open);
          } else {
            matrix.rotateY(_lift * open * -hinge.x);
          }
          matrix.rotateZ(turn * open);
        }
        matrix.scaleByDouble(scale, scale, 1, 1);

        return Opacity(
          opacity: (v / 0.22).clamp(0.0, 1.0),
          child: Transform(alignment: hinge, transform: matrix, child: child),
        );
      },
    );
  }
}

/// **Rasgar para revelar.** Uma borda de papel corre a partir de [origin] e
/// deixa o conteúdo atrás dela, como quem arranca a tira que cobria a frase.
///
/// Com a animação em 0 não há nada; em 1, o conteúdo inteiro, sem recorte.
class TearReveal extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;
  final int seed;

  /// De onde o rasgo parte, em fração da largura. Em 0 corre da esquerda para
  /// a direita; no meio, abre para os dois lados.
  final double origin;

  /// Largura da tira de papel que corre na frente.
  final double strip;

  const TearReveal({
    super.key,
    required this.animation,
    required this.child,
    this.seed = 1,
    this.origin = 0,
    this.strip = 12,
  });

  @override
  Widget build(BuildContext context) {
    final tear = _Tear(animation, seed, origin, strip);
    return CustomPaint(
      foregroundPainter: _TearPainter(tear),
      child: ClipPath(clipper: _TearClipper(tear), child: child),
    );
  }
}

class _Tear {
  final Animation<double> animation;
  final int seed;
  final double origin;
  final double strip;

  const _Tear(this.animation, this.seed, this.origin, this.strip);

  bool get done => animation.value >= 1;
  bool get idle => animation.value <= 0;

  double _wave(int side, double y) => TornContour.at(seed + side, y * 1.6) * 7;

  /// Borda direita (`side` 1) ou esquerda (`side` -1) em [y].
  double edge(Size size, int side, double y) {
    final start = size.width * origin;
    final t = Curves.easeInOutCubic.transform(animation.value);
    return side > 0
        ? start + t * (size.width - start + 16) + _wave(1, y)
        : start - t * (start + 16) + _wave(2, y);
  }

  bool same(_Tear old) =>
      identical(animation, old.animation) &&
      seed == old.seed &&
      origin == old.origin &&
      strip == old.strip;
}

class _TearClipper extends CustomClipper<Path> {
  final _Tear tear;

  _TearClipper(this.tear) : super(reclip: tear.animation);

  @override
  Path getClip(Size size) {
    if (tear.idle) return Path();
    // Folga em volta: no fim nada pode cortar o acento nem a quina da letra.
    if (tear.done) return Path()..addRect((Offset.zero & size).inflate(24));

    final path = Path();
    final left = tear.origin == 0;
    path.moveTo(left ? -24 : tear.edge(size, -1, 0), -8);
    path.lineTo(tear.edge(size, 1, 0), -8);
    for (var y = 0.0; y <= size.height + 8; y += 3) {
      path.lineTo(tear.edge(size, 1, y), y);
    }
    if (left) {
      path.lineTo(-24, size.height + 8);
    } else {
      for (var y = size.height + 8; y >= 0; y -= 3) {
        path.lineTo(tear.edge(size, -1, y), y);
      }
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TearClipper old) => !tear.same(old.tear);
}

class _TearPainter extends CustomPainter {
  final _Tear tear;

  _TearPainter(this.tear) : super(repaint: tear.animation);

  @override
  void paint(Canvas canvas, Size size) {
    if (tear.idle || tear.done) return;
    canvas.clipRect(Offset.zero & size);

    // A tira afina ao terminar, para não sumir de uma vez.
    final width = tear.strip * math.sin(tear.animation.value * math.pi);
    for (final side in tear.origin == 0 ? const [1] : const [1, -1]) {
      final points = <Offset>[
        for (var y = 0.0; y <= size.height + 3; y += 3)
          Offset(tear.edge(size, side, y), y),
        for (var y = size.height + 3; y >= 0; y -= 3)
          Offset(
            tear.edge(size, side, y) +
                side * width * (1 + 0.5 * TornContour.noise(tear.seed, y / 9)),
            y,
          ),
      ];
      canvas.drawPath(
        Path()..addPolygon(points, true),
        Paint()..color = TornEdge.paper,
      );
    }
  }

  @override
  bool shouldRepaint(_TearPainter old) => !tear.same(old.tear);
}
