import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/graffiti/torn_edge.dart';

/// A geometria de um cartaz sendo rasgado da direita para a esquerda.
///
/// `t` é o quanto já saiu: 0 é o cartaz inteiro, 1 é o muro limpo. As duas
/// pontas ficam fora da tela, então nenhuma borda aparece parada no canto.
class PosterRip {
  final int seed;

  /// Lado que rasga na frente: 1 puxa por baixo, -1 por cima.
  final double slant;

  const PosterRip({this.seed = 1, this.slant = 1});

  static const _overrun = 44.0;
  static const _step = 4.0;

  /// Quanto a borda anda, em pixels, de `t` 0 a 1.
  static double travel(double width) => width + _overrun * 2;

  double front(Size size, double t) =>
      size.width + _overrun - t * travel(size.width);

  /// Onde a impressão acaba, na altura [y].
  double ink(Size size, double t, double y) {
    final lean = (0.5 - y / size.height) * 74 * math.sin(t * math.pi) * slant;
    return front(size, t) + lean + TornContour.at(seed, y) * 15;
  }

  /// Fibra que sobra além da impressão.
  double fiber(double y) => math.max(
    3,
    10 +
        9 * TornContour.noise(seed + 9, y / 40) +
        2.4 * TornContour.noise(seed + 3, y / 5),
  );

  /// O que resta do cartaz.
  Path sheet(Size size, double t) {
    // Parado, o recorte é a própria tela: nada de contornar 200 pontos à toa.
    if (t <= 0) return Path()..addRect(Offset.zero & size);
    final path = Path()..moveTo(-_overrun, 0);
    for (var y = 0.0; y <= size.height + _step; y += _step) {
      path.lineTo(ink(size, t, y), y);
    }
    return path
      ..lineTo(-_overrun, size.height + _step)
      ..close();
  }

  /// O que o rasgo já descobriu.
  Path revealed(Size size, double t) {
    final path = Path()..moveTo(size.width + _overrun, 0);
    for (var y = 0.0; y <= size.height + _step; y += _step) {
      path.lineTo(ink(size, t, y), y);
    }
    return path
      ..lineTo(size.width + _overrun, size.height + _step)
      ..close();
  }

  Path _band(Size size, double t, double extra) {
    final path = Path();
    for (var y = 0.0; y <= size.height + _step; y += _step) {
      final x = ink(size, t, y) - 1;
      y == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    for (var y = size.height + _step; y >= 0; y -= _step) {
      path.lineTo(ink(size, t, y) + fiber(y) + extra, y);
    }
    return path..close();
  }

  /// A borda de papel e a sombra que ela joga no cartaz de baixo.
  void paintEdge(Canvas canvas, Size size, double t) {
    if (t <= 0 || t >= 1) return;
    final shadow = Paint()..color = const Color(0x26000000);
    for (final reach in const [5.0, 12.0, 22.0]) {
      canvas.drawPath(_band(size, t, reach), shadow);
    }
    canvas.drawPath(_band(size, t, 0), Paint()..color = TornEdge.paper);
  }

  /// Lascas que se soltam da borda e caem enquanto ela passa.
  void paintScraps(Canvas canvas, Size size, double t) {
    if (t <= 0 || t >= 1) return;
    const count = 14;
    const life = 0.42;
    for (var i = 0; i < count; i++) {
      double roll(int salt) =>
          0.5 + 0.5 * TornContour.noise(seed + salt, i * 7.0);
      final birth = 0.03 + (i / count) * (1 - life - 0.03);
      final age = (t - birth) / life;
      if (age <= 0 || age >= 1) continue;

      final y0 = roll(21) * size.height * 0.85;
      final x = ink(size, birth, y0) + 12 + (roll(33) - 0.4) * 90 * age;
      final y = y0 - 26 * age + 300 * age * age;
      final side = 5 + 9 * roll(47);

      canvas
        ..save()
        ..translate(x, y)
        ..rotate((roll(59) - 0.5) * 9 * age + i)
        // Vira no ar: a lasca aparece de lado e volta.
        ..scale(1, 0.35 + 0.65 * math.cos(age * 7 + i).abs());
      canvas.drawPath(
        Path()..addPolygon([
          Offset(-side, -side * 0.5),
          Offset(side * 0.3, -side * 0.8),
          Offset(side, side * 0.1),
          Offset(side * 0.2, side * 0.7),
          Offset(-side * 0.7, side * 0.5),
        ], true),
        Paint()
          ..color = TornEdge.paper.withValues(
            alpha: (1 - age * age).clamp(0.0, 1.0),
          ),
      );
      canvas.restore();
    }
  }
}

/// Recorta o cartaz de cima no que ainda não rasgou.
class RipSheetClipper extends CustomClipper<Path> {
  final PosterRip rip;
  final Animation<double> animation;

  RipSheetClipper(this.rip, this.animation) : super(reclip: animation);

  @override
  Path getClip(Size size) => rip.sheet(size, animation.value);

  @override
  bool shouldReclip(RipSheetClipper old) => old.rip != rip;
}

/// A borda de papel, na mesma folha do cartaz recortado.
class RipEdgePainter extends CustomPainter {
  final PosterRip rip;
  final Animation<double> animation;

  RipEdgePainter(this.rip, this.animation) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) =>
      rip.paintEdge(canvas, size, animation.value);

  @override
  bool shouldRepaint(RipEdgePainter old) => old.rip != rip;
}

class RipScrapsPainter extends CustomPainter {
  final PosterRip rip;
  final Animation<double> animation;

  RipScrapsPainter(this.rip, this.animation) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) =>
      rip.paintScraps(canvas, size, animation.value);

  @override
  bool shouldRepaint(RipScrapsPainter old) => old.rip != rip;
}

/// Troca de rota em que a tela atual é rasgada e a nova aparece por baixo.
/// Só a saída do onboarding usa: é o último cartaz saindo do muro.
PageRouteBuilder vibesterRipRoute(Widget page, RouteSettings settings) {
  const rip = PosterRip(seed: 83, slant: -1);
  return PageRouteBuilder(
    settings: settings,
    transitionDuration: AppMotion.rip,
    reverseTransitionDuration: AppMotion.exitDuration,
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (context, animation, _, child) {
      if (context.reduceMotion) return child;
      final eased = animation.drive(CurveTween(curve: AppMotion.standard));
      return CustomPaint(
        foregroundPainter: _RipRoutePainter(rip, eased),
        child: ClipPath(clipper: _RevealClipper(rip, eased), child: child),
      );
    },
  );
}

class _RevealClipper extends CustomClipper<Path> {
  final PosterRip rip;
  final Animation<double> animation;

  _RevealClipper(this.rip, this.animation) : super(reclip: animation);

  @override
  Path getClip(Size size) => animation.value >= 1
      ? (Path()..addRect(Offset.zero & size))
      : rip.revealed(size, animation.value);

  @override
  bool shouldReclip(_RevealClipper old) => old.animation != animation;
}

class _RipRoutePainter extends CustomPainter {
  final PosterRip rip;
  final Animation<double> animation;

  _RipRoutePainter(this.rip, this.animation) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    rip
      ..paintEdge(canvas, size, animation.value)
      ..paintScraps(canvas, size, animation.value);
  }

  @override
  bool shouldRepaint(_RipRoutePainter old) => old.animation != animation;
}
