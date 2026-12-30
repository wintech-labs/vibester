import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';

/// **Papel rasgado → a foto é um cartaz.**
///
/// Termina a base de uma foto num rasgo de papel. É uma assinatura, então
/// aparece em **dois lugares só**: nas fotos do EXPLORAR e na foto do topo do
/// detalhe do evento. Foto postada por gente e foto de estabelecimento não
/// rasgam nunca: ali a imagem é da pessoa, não um cartaz.
///
/// A passagem da foto para o papel é macia de propósito, e em camadas, como no
/// papel de verdade: a tinta desbota, aparece a fibra e só então o papel acaba.
/// Cada camada tem a própria borda irregular e levemente esfumada. Um degradê
/// só, paralelo à borda, vira névoa; sem passagem, o branco corta a foto.
///
/// Custo: um recorte e **um** desenho, sem desfoque e sem animação. A mesma
/// [seed] dá sempre o mesmo rasgo — passe uma por item para as fotos vizinhas
/// não saírem iguais.
class TornEdge extends StatelessWidget {
  final Widget child;
  final int seed;

  /// Altura da ondulação, para cima e para baixo da linha média.
  final double amplitude;

  /// Até onde a tinta desbota, foto adentro.
  final double feather;

  /// Raio dos cantos de cima. A base é o rasgo.
  final double topRadius;

  const TornEdge({
    super.key,
    required this.child,
    this.seed = 1,
    this.amplitude = 4,
    this.feather = 28,
    this.topRadius = AppRadius.md,
  });

  /// Tom do papel no tema escuro. Marfim frio, não branco: ao lado da foto
  /// escura o branco puro vira um risco de luz.
  static const _paper = Color(0xFFE6E0EA);

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;

    return ClipPath(
      clipper: _TornClipper(
        seed: seed,
        amplitude: amplitude,
        topRadius: topRadius,
      ),
      child: CustomPaint(
        foregroundPainter: _TornPainter(
          seed: seed,
          amplitude: amplitude,
          feather: feather,
          paper: light ? Colors.white : _paper,
          // No claro o papel é quase da cor da página: um fio define a borda.
          rim: light ? context.colors.outline : null,
        ),
        willChange: false,
        child: child,
      ),
    );
  }
}

/// O contorno do rasgo: ruído suave em quatro escalas, sempre igual para a
/// mesma semente. Ondas longas dão o gesto da mão, as curtas são a fibra.
class _TornContour {
  _TornContour._();

  static const _step = 1.8;

  static double _hash(int seed, int i) {
    var h = (seed * 374761393 + i * 668265263) & 0x7FFFFFFF;
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
    return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF * 2 - 1;
  }

  static double _noise(int seed, double x) {
    final i = x.floor();
    final f = x - i;
    final t = f * f * (3 - 2 * f);
    return _hash(seed, i) * (1 - t) + _hash(seed, i + 1) * t;
  }

  /// Altura do contorno em [x], de -1 a 1 (aproximadamente).
  static double at(int seed, double x) =>
      _noise(seed, x / 104) * 0.56 +
      _noise(seed + 71, x / 37) * 0.32 +
      _noise(seed + 173, x / 13) * 0.17 +
      _noise(seed + 311, x / 5) * 0.07;

  static List<Offset> points(Size size, int seed, double amplitude) {
    final base = size.height - amplitude * 1.2;
    final count = (size.width / _step).ceil() + 1;
    return [
      for (var i = 0; i < count; i++)
        Offset(
          math.min(i * _step, size.width),
          math.min(size.height, base + at(seed, i * _step) * amplitude),
        ),
    ];
  }

  /// Linha curva passando pelos pontos médios: sem quina, sem serrilhado.
  static void trace(Path path, List<Offset> points) {
    path.lineTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final mid = Offset(
        (points[i].dx + points[i + 1].dx) / 2,
        (points[i].dy + points[i + 1].dy) / 2,
      );
      path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
  }
}

class _TornClipper extends CustomClipper<Path> {
  final int seed;
  final double amplitude;
  final double topRadius;

  const _TornClipper({
    required this.seed,
    required this.amplitude,
    required this.topRadius,
  });

  @override
  Path getClip(Size size) {
    if (size.isEmpty) return Path()..addRect(Offset.zero & size);

    final r = math.min(topRadius, size.shortestSide / 2);
    final path = Path()..moveTo(0, r);
    final points = _TornContour.points(size, seed, amplitude);

    _TornContour.trace(path, points);
    path.lineTo(size.width, r);
    if (r > 0) {
      path
        ..arcToPoint(
          Offset(size.width - r, 0),
          radius: Radius.circular(r),
          clockwise: false,
        )
        ..lineTo(r, 0)
        ..arcToPoint(
          Offset(0, r),
          radius: Radius.circular(r),
          clockwise: false,
        );
    } else {
      path
        ..lineTo(size.width, 0)
        ..lineTo(0, 0);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornClipper old) =>
      old.seed != seed ||
      old.amplitude != amplitude ||
      old.topRadius != topRadius;
}

class _TornPainter extends CustomPainter {
  final int seed;
  final double amplitude;
  final double feather;
  final Color paper;
  final Color? rim;

  const _TornPainter({
    required this.seed,
    required this.amplitude,
    required this.feather,
    required this.paper,
    required this.rim,
  });

  /// Sombra no pé do papel: dá a espessura da folha.
  static const _shade = Color(0xFF3A3244);

  double _noise(int salt, double x) => _TornContour._noise(seed + salt, x);

  /// Espessura da fibra em [x]: quase some num trecho, engrossa no outro.
  double _fiber(double x) {
    final body =
        (0.5 + 0.5 * _noise(409, x / 46)) * (0.72 + 0.28 * _noise(457, x / 17));
    final rough = 0.7 * _noise(499, x / 4.2) + 0.4 * _noise(503, x / 2.3);
    return math.max(0.6, (1.4 + 8 * body + rough) * amplitude / 5);
  }

  /// Altura da tinta desbotada acima da fibra, em [x].
  double _wash(double x) {
    final body = 0.5 + 0.34 * _noise(557, x / 33) + 0.22 * _noise(601, x / 11);
    final rough = 0.9 * _noise(733, x / 3.9) + 0.55 * _noise(739, x / 2.1);
    return math.max(1, feather * (0.1 + 0.5 * body) + rough);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final edge = _TornContour.points(size, seed, amplitude);

    // Uma malha só, com a transparência em cada vértice: as camadas saem
    // contínuas e custam um desenho, em vez de várias pinturas ou desfoque.
    const rows = 5;
    final columns = edge.length;
    final positions = Float32List(columns * rows * 2);
    final colors = Int32List(columns * rows);
    final indices = Uint16List((columns - 1) * (rows - 1) * 6);

    final tones = [
      paper.withValues(alpha: 0),
      paper.withValues(alpha: 0.2),
      paper.withValues(alpha: 0.32),
      paper.withValues(alpha: 0.9),
      Color.lerp(paper, _shade, 0.16)!.withValues(alpha: 0.95),
    ].map((color) => color.toARGB32()).toList();

    var v = 0;
    for (final point in edge) {
      final fiber = point.dy - _fiber(point.dx);
      final wash = fiber - _wash(point.dx);
      final heights = [
        wash - feather * 0.32,
        wash,
        // A segunda borda é mais seca que a primeira, sem passar por cima dela.
        fiber - math.min(2.2, (fiber - wash) * 0.6),
        fiber,
        size.height + 1,
      ];
      for (final (row, y) in heights.indexed) {
        positions[v * 2] = point.dx;
        positions[v * 2 + 1] = y;
        colors[v++] = tones[row];
      }
    }

    var n = 0;
    for (var c = 0; c < columns - 1; c++) {
      for (var r = 0; r < rows - 1; r++) {
        final a = c * rows + r;
        indices[n++] = a;
        indices[n++] = a + 1;
        indices[n++] = a + rows;
        indices[n++] = a + 1;
        indices[n++] = a + rows + 1;
        indices[n++] = a + rows;
      }
    }

    final mesh = ui.Vertices.raw(
      VertexMode.triangles,
      positions,
      colors: colors,
      indices: indices,
    );
    canvas.drawVertices(mesh, BlendMode.dst, Paint());
    mesh.dispose();

    if (rim case final color?) {
      final path = Path()..moveTo(-8, edge.first.dy);
      _TornContour.trace(path, edge);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_TornPainter old) =>
      old.seed != seed ||
      old.amplitude != amplitude ||
      old.feather != feather ||
      old.paper != paper ||
      old.rim != rim;
}
