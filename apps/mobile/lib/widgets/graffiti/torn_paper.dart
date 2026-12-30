import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/widgets/graffiti/torn_edge.dart';

/// Um pedaço de papel impresso, rasgado nos lados pedidos.
///
/// São duas folhas do mesmo rasgo: a de baixo é o papel cru e a de cima, um
/// pouco menor, é a impressão. A sobra irregular entre elas é a fibra branca.
/// Usa o contorno do [TornEdge], então os rasgos do app são todos parentes.
class TornPaper extends StatelessWidget {
  final Widget child;
  final int seed;
  final bool left;
  final bool top;
  final bool right;
  final bool bottom;

  /// Altura da ondulação do rasgo.
  final double amplitude;

  /// Largura média da fibra que sobra além da impressão.
  final double fiber;

  const TornPaper({
    super.key,
    required this.child,
    this.seed = 1,
    this.left = true,
    this.top = true,
    this.right = true,
    this.bottom = true,
    this.amplitude = 4,
    this.fiber = 6,
  });

  Path _outline(Size size, double fiber) {
    double cut(int side, double at) {
      final wave = amplitude * (1.1 + TornContour.at(seed + side, at));
      if (fiber == 0) return wave;
      final body =
          0.75 +
          0.75 * TornContour.noise(seed + side + 409, at / 21) +
          0.3 * TornContour.noise(seed + side + 5, at / 4);
      return wave + math.max(1.5, fiber * body);
    }

    const step = 3.0;
    final corner = amplitude * 2.4 + fiber * 1.4;
    final l = left ? corner : 0.0;
    final t = top ? corner : 0.0;
    final r = size.width - (right ? corner : 0);
    final b = size.height - (bottom ? corner : 0);

    final points = <Offset>[
      for (var x = l; x <= r; x += step) Offset(x, top ? cut(1, x) : 0),
      for (var y = t; y <= b; y += step)
        Offset(size.width - (right ? cut(2, y) : 0), y),
      // Sem isto um lado inteiro terminaria até um passo antes da quina.
      if (!right && !bottom) Offset(size.width, size.height),
      for (var x = r; x >= l; x -= step)
        Offset(x, size.height - (bottom ? cut(3, x) : 0)),
      if (!left && !bottom) Offset(0, size.height),
      for (var y = b; y >= t; y -= step) Offset(left ? cut(4, y) : 0, y),
    ];
    return Path()..addPolygon(points, true);
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PaperPainter(this),
      child: ClipPath(clipper: _PrintClipper(this), child: child),
    );
  }

  bool _sameShape(TornPaper other) =>
      seed == other.seed &&
      left == other.left &&
      top == other.top &&
      right == other.right &&
      bottom == other.bottom &&
      amplitude == other.amplitude &&
      fiber == other.fiber;
}

class _PrintClipper extends CustomClipper<Path> {
  final TornPaper paper;

  const _PrintClipper(this.paper);

  @override
  Path getClip(Size size) => paper._outline(size, paper.fiber);

  @override
  bool shouldReclip(_PrintClipper old) => !paper._sameShape(old.paper);
}

class _PaperPainter extends CustomPainter {
  final TornPaper paper;

  const _PaperPainter(this.paper);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final path = paper._outline(size, 0);

    // Sombra em três passos em vez de desfoque: são até sete papéis se
    // mexendo juntos, e cada desfoque custaria uma passada da GPU por quadro.
    final shadow = Paint()..color = const Color(0x24000000);
    for (final drop in const [2.0, 4.5, 8.0]) {
      canvas.drawPath(path.shift(Offset(0, drop)), shadow);
    }
    canvas.drawPath(path, Paint()..color = TornEdge.paper);
  }

  @override
  bool shouldRepaint(_PaperPainter old) => !paper._sameShape(old.paper);
}
