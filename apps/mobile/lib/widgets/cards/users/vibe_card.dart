import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// Cartão da vibe no perfil: cor, cena e mascote próprios de cada uma.
///
/// O mascote passa da borda de cima; quem monta a tela deixa pelo menos
/// [overhang] livre acima do cartão.
class VibeCard extends StatelessWidget {
  final Vibe vibe;

  /// Nulo no perfil dos outros, onde o cartão só informa.
  final VoidCallback? onTap;

  const VibeCard({super.key, required this.vibe, this.onTap});

  static const double overhang = 14;
  static const double _height = 108;

  @override
  Widget build(BuildContext context) {
    final type = context.typography;

    return Semantics(
      button: onTap != null,
      child: VibesterPressable(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: AppRadius.mdAll,
                child: CustomPaint(painter: _VibeScene(vibe)),
              ),
            ),
            // O texto manda na altura: com fonte aumentada o cartão cresce.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _height),
              child: Row(
                children: [
                  Expanded(
                    flex: 11,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Branco nos dois temas: a cor do cartão é a mesma.
                          Text(
                            vibe.nome,
                            style: type.titleSmall.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            vibe.frase,
                            style: type.bodySmall.copyWith(
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 9),
                ],
              ),
            ),
            Positioned.fill(
              top: -overhang,
              right: AppSpacing.md,
              bottom: 6,
              child: Align(
                alignment: Alignment.bottomRight,
                child: FractionallySizedBox(
                  widthFactor: 0.45,
                  child: Image.asset(
                    vibe.mascote,
                    height: _height + overhang - 6,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomRight,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A cena atrás do mascote, tom sobre tom. Desenhada numa folha de 350x124 e
/// ajustada para cobrir o cartão pela direita, onde fica o mascote.
class _VibeScene extends CustomPainter {
  final Vibe vibe;

  const _VibeScene(this.vibe);

  static const _sheet = Size(350, 124);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = vibe.fundo);

    final scale = math.max(
      size.width / _sheet.width,
      size.height / _sheet.height,
    );
    canvas
      ..save()
      ..translate(
        size.width - _sheet.width * scale,
        (size.height - _sheet.height * scale) / 2,
      )
      ..scale(scale);
    _draw(canvas);
    canvas.restore();
  }

  Paint _fill([double opacity = 1]) =>
      Paint()..color = vibe.traco.withValues(alpha: opacity);

  Paint _line(double width) => Paint()
    ..color = vibe.traco
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width;

  void _draw(Canvas canvas) {
    void dot(double x, double y, double r, [Paint? paint]) =>
        canvas.drawCircle(Offset(x, y), r, paint ?? _fill());
    void box(
      double x,
      double y,
      double w,
      double h,
      double r, [
      Paint? paint,
    ]) => canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
      paint ?? _fill(),
    );

    switch (vibe) {
      case Vibe.balada: // feixes de luz
        for (var i = 0; i < 9; i++) {
          final a = (200 + i * 20) * math.pi / 180;
          canvas.drawPath(
            Path()
              ..moveTo(272, 128)
              ..lineTo(272 + 420 * math.cos(a), 128 + 420 * math.sin(a))
              ..lineTo(
                272 + 420 * math.cos(a + .15),
                128 + 420 * math.sin(a + .15),
              )
              ..close(),
            _fill(.55),
          );
        }
      case Vibe.eletronico: // ondas do grave
        for (var r = 26.0; r < 100; r += 22) {
          dot(268, 64, r, _line(2.5));
        }
      case Vibe.rock: // raios
        for (final (x, y, k) in const [(212.0, 14.0, 1.0), (322.0, 30.0, .8)]) {
          canvas.drawPath(
            Path()..addPolygon([
              for (final (px, py) in const [
                (18, 0), (-6, 48), (10, 48), (-4, 92), //
                (30, 36), (13, 36), (28, 0),
              ])
                Offset(x + px * k, y + py * k),
            ], true),
            _fill(),
          );
        }
      case Vibe.sertanejo: // cordas de violão vibrando
        for (var i = 0; i < 5; i++) {
          final path = Path()..moveTo(180, 20.0 + i * 21);
          for (var j = 0; j < 4; j++) {
            path.relativeQuadraticBezierTo(22, j.isEven ? -14 : 14, 44, 0);
          }
          canvas.drawPath(path, _line(2.5));
        }
      case Vibe.festival: // bandeirinhas
        canvas.drawPath(
          Path()
            ..moveTo(150, -4)
            ..quadraticBezierTo(250, 44, 354, 2),
          _line(2),
        );
        for (var i = 0; i < 8; i++) {
          final x = 168.0 + i * 24;
          final y = 4 + 17 * math.sin((i + 1) / 9 * math.pi);
          canvas.drawPath(
            Path()..addPolygon([
              Offset(x, y),
              Offset(x + 16, y),
              Offset(x + 8, y + 17),
            ], true),
            _fill(),
          );
        }
      case Vibe.boteco: // bolhas do chope
        for (final (x, y, r) in const [
          (205.0, 96.0, 9.0), (222.0, 58.0, 14.0), (250.0, 22.0, 8.0), //
          (330.0, 30.0, 12.0), (338.0, 88.0, 7.0), (192.0, 28.0, 6.0),
          (300.0, 10.0, 6.0), (232.0, 108.0, 5.0), (322.0, 62.0, 5.0),
          (270.0, 50.0, 40.0),
        ]) {
          dot(x, y, r, _line(2.5));
        }
      case Vibe.gastronomia: // toalha xadrez
        for (var i = 0; i < 70; i++) {
          final x = i % 10, y = i ~/ 10;
          if ((x + y).isEven) box(190.0 + x * 18, y * 18, 18, 18, 0, _fill(.6));
        }
      case Vibe.churrasco: // fagulhas
        for (final (x, y, r) in const [
          (196.0, 96.0, 4.0), (208.0, 60.0, 3.0), (222.0, 24.0, 4.0), //
          (240.0, 80.0, 3.0), (190.0, 30.0, 2.5), (330.0, 20.0, 4.0),
          (338.0, 70.0, 3.0), (318.0, 100.0, 4.0), (262.0, 12.0, 3.0),
          (300.0, 8.0, 2.5), (214.0, 110.0, 3.0),
        ]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, y - r * 2.4)
              ..relativeQuadraticBezierTo(r * 1.6, r * 2, 0, r * 3.6)
              ..relativeQuadraticBezierTo(-r * 1.6, -r * 1.6, 0, -r * 3.6),
            _fill(),
          );
        }
        box(0, 112, 350, 12, 0, _fill(.45));
      case Vibe.cafe: // vapor
        for (var i = 0; i < 3; i++) {
          canvas.drawPath(
            Path()
              ..moveTo(196.0 + i * 17, 92.0 - i % 2 * 14)
              ..relativeQuadraticBezierTo(-10, -13, 0, -26)
              ..relativeQuadraticBezierTo(10, -13, 0, -26),
            _line(3),
          );
        }
      case Vibe.aconchego: // lua e estrelas
        dot(226, 36, 20);
        dot(235, 30, 18, Paint()..color = vibe.fundo);
        for (final (x, y) in const [
          (262.0, 18.0), (300.0, 30.0), (334.0, 16.0), //
          (196.0, 70.0), (322.0, 60.0),
        ]) {
          dot(x, y, 2.2);
        }
        box(0, 108, 350, 16, 0, _fill(.5));
      case Vibe.games: // pixels
        for (final (x, y) in const [
          (200.0, 20.0), (214.0, 20.0), (214.0, 34.0), (330.0, 24.0), //
          (316.0, 38.0), (330.0, 38.0), (196.0, 92.0), (210.0, 106.0),
          (336.0, 96.0), (322.0, 82.0), (244.0, 14.0), (300.0, 10.0),
        ]) {
          box(x, y, 14, 14, 0);
        }
      case Vibe.sobremesa: // granulado
        for (var i = 0; i < 26; i++) {
          canvas
            ..save()
            ..translate(196.0 + i * 47 % 158, 2.0 + i * 29 % 118)
            ..rotate(i * 53 * math.pi / 180);
          box(-6, -2, 13, 4.5, 2.2);
          canvas.restore();
        }
      case Vibe.cinema: // tira de filme
        canvas
          ..save()
          ..translate(270, 60)
          ..rotate(-9 * math.pi / 180)
          ..translate(-270, -60);
        box(176, 22, 210, 80, 0, _fill(.55));
        final hole = Paint()..color = vibe.fundo;
        for (var i = 0; i < 10; i++) {
          box(182.0 + i * 20, 28, 10, 8, 1.5, hole);
          box(182.0 + i * 20, 88, 10, 8, 1.5, hole);
        }
        canvas.restore();
      case Vibe.leitura: // linhas de texto
        for (var i = 0; i < 6; i++) {
          box(196.0 + i % 2 * 14, 14.0 + i * 18, 170.0 - i % 3 * 24, 3, 1.5);
        }
      case Vibe.treino: // rastro de velocidade
        for (var i = 0; i < 7; i++) {
          box(168.0 + i * 37 % 60, 12.0 + i * 16, 120.0 - i * 23 % 60, 4, 2);
        }
      case Vibe.trilha: // montanhas
        canvas.drawPath(
          Path()..addPolygon(const [
            Offset(160, 124),
            Offset(214, 50),
            Offset(244, 88),
            Offset(290, 20),
            Offset(354, 110),
            Offset(354, 124),
          ], true),
          _fill(.7),
        );
      case Vibe.viagem: // rota pontilhada
        final route = Path()
          ..moveTo(186, 104)
          ..cubicTo(214, 30, 236, 120, 262, 60)
          ..cubicTo(288, 0, 330, 40, 344, 14);
        for (final metric in route.computeMetrics()) {
          for (var d = 0.0; d < metric.length; d += 11) {
            final at = metric.getTangentForOffset(d)!.position;
            dot(at.dx, at.dy, 2);
          }
        }
        dot(186, 104, 6);
      case Vibe.rua: // rampa
        canvas.drawPath(
          Path()
            ..moveTo(176, 124)
            ..cubicTo(240, 124, 330, 110, 350, 30)
            ..lineTo(350, 124)
            ..close(),
          _fill(.6),
        );
        for (var i = 0; i < 15; i++) {
          dot(196.0 + i % 5 * 14, 14.0 + i ~/ 5 * 14, 4.0 - i ~/ 5);
        }
      case Vibe.nenhuma: // folha em branco
        for (var i = 0; i < 48; i++) {
          dot(190.0 + i % 8 * 22, 12.0 + i ~/ 8 * 22, 1.8);
        }
    }
  }

  @override
  bool shouldRepaint(_VibeScene old) => old.vibe != vibe;
}
