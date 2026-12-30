import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/vibe.dart';
import 'package:mobile/widgets/graffiti/torn_edge.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';
import 'package:mobile/widgets/onboarding/poster_parts.dart';

/// 5. A caixa misteriosa: treme, a tampa voa, a cor da vibe toma o cartaz e o
/// mascote dela salta para fora.
///
/// Tudo sai de um controller só (`_open`), em milissegundos:
///
/// ```text
///    0 –  800  treme cada vez mais, com luz vazando pela fresta
///  800         a tampa voa; a cor se espalha e o papel picado sobe
///  840 – 1340  o mascote sobe de dentro da caixa
/// 1340 – 1800  ele cai na frente dela, que encolhe e some atrás
/// 1650 – 2700  o nome da vibe aparece rasgando, depois a frase
/// ```
class VibeBoxPoster extends StatefulWidget {
  final PosterScope scope;

  /// Nula enquanto os lugares não foram escolhidos: a caixa fica fechada, fora
  /// de cena.
  final Vibe? vibe;

  const VibeBoxPoster({super.key, required this.scope, required this.vibe});

  static const openDuration = Duration(milliseconds: 2800);

  @override
  State<VibeBoxPoster> createState() => _VibeBoxPosterState();
}

class _VibeBoxPosterState extends State<VibeBoxPoster>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open;

  /// Já mandou abrir. O que diz a vibe só existe para o leitor de tela depois.
  bool _opened = false;

  /// A revelação terminou. Até lá o botão fica apagado: um toque repetido no
  /// "Abrir" não pode pular a surpresa.
  bool _shown = false;

  int _lastMs = 0;

  @override
  void initState() {
    super.initState();
    _open = AnimationController(
      vsync: this,
      duration: VibeBoxPoster.openDuration,
    )..addListener(_feel);
    _open.addStatusListener((status) {
      if (status.isCompleted) setState(() => _shown = true);
    });
  }

  @override
  void didUpdateWidget(VibeBoxPoster old) {
    super.didUpdateWidget(old);
    if (old.vibe == widget.vibe) return;
    // Voltou, trocou os lugares e a vibe mudou: caixa nova, fechada.
    _open.value = 0;
    _opened = false;
    _shown = false;
    if (widget.vibe case final vibe?) {
      precacheImage(AssetImage(vibe.mascote), context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  /// O que a mão sente, nos mesmos instantes do desenho.
  void _feel() {
    final now = (_open.value * VibeBoxPoster.openDuration.inMilliseconds)
        .round();
    bool crossed(int ms) => _lastMs < ms && now >= ms;
    if (_open.isAnimating) {
      if (const [120, 360, 560, 700].any(crossed)) {
        HapticFeedback.lightImpact();
      }
      if (crossed(_BoxPose.pop)) HapticFeedback.heavyImpact();
      if (crossed(_BoxPose.land)) HapticFeedback.mediumImpact();
    }
    _lastMs = now;
  }

  void _start() {
    if (_opened || widget.vibe == null) return;
    setState(() => _opened = true);
    if (context.reduceMotion) {
      _open.value = 1;
    } else {
      _open.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vibe = widget.vibe ?? Vibe.nenhuma;
    final scope = widget.scope;
    // As frases da revelação usam as mesmas peças, no relógio da caixa.
    final reveal = PosterScope(
      index: scope.index,
      total: scope.total,
      intro: _open,
      onNext: null,
    );

    return PosterSheet(
      ground: OnboardingPrints.groundNight,
      color: PrintInks.night,
      builder: (context) => Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: _Flood(vibe: vibe, animation: _open),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.xl,
                    AppSpacing.screen,
                    0,
                  ),
                  child: Stack(
                    children: [
                      _before(
                        PosterTitle(
                          scope: scope,
                          lines: const ['Sua vibe', 'tá na caixa'],
                          accent: 0,
                          size: 58,
                          start: 120,
                        ),
                      ),
                      _after(
                        PosterTitle(
                          scope: reveal,
                          lines: ['Sua vibe é', vibe.nome],
                          accent: 1,
                          size: 58,
                          start: 1650,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _start,
                    // O botão embaixo já faz isto para o leitor de tela.
                    excludeFromSemantics: true,
                    child: _Stage(vibe: vibe, intro: scope.intro, open: _open),
                  ),
                ),
                Padding(
                  padding: AppSpacing.screenH,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _before(
                        PosterFade(
                          animation: scope.beat(900, 420),
                          child: _line(context, 'Toca nela pra abrir.'),
                        ),
                      ),
                      _after(
                        PosterFade(
                          animation: reveal.beat(2250, 420),
                          child: _line(context, vibe.frase),
                        ),
                      ),
                    ],
                  ),
                ),
                PosterFooter(
                  scope: PosterScope(
                    index: scope.index,
                    total: scope.total,
                    intro: scope.intro,
                    onNext: !_opened
                        ? _start
                        : _shown
                        ? scope.onNext
                        : null,
                  ),
                  cta: _opened ? 'Continuar' : 'Abrir a caixa',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: context.typography.titleMedium.copyWith(
      color: context.colors.textPrimary,
    ),
  );

  Widget _before(Widget child) => ExcludeSemantics(
    excluding: _opened,
    child: AnimatedOpacity(
      opacity: _opened ? 0 : 1,
      duration: context.adaptiveMotion(AppMotion.normal),
      child: child,
    ),
  );

  Widget _after(Widget child) => ExcludeSemantics(
    excluding: !_opened,
    child: Semantics(liveRegion: _opened, child: child),
  );
}

// ---------------------------------------------------------------------------
// A cor da vibe tomando o cartaz
// ---------------------------------------------------------------------------

/// O papel da noite rasga a partir da caixa e mostra o da vibe por baixo, com
/// raios no tom do desenho dela.
class _Flood extends StatelessWidget {
  final Vibe vibe;
  final Animation<double> animation;

  const _Flood({required this.vibe, required this.animation});

  @override
  Widget build(BuildContext context) {
    final spread = animation.drive(
      CurveTween(curve: _BoxPose.span(_BoxPose.pop, 620, Curves.easeOutCubic)),
    );
    return CustomPaint(
      painter: _FloodRim(spread),
      child: ClipPath(
        clipper: _FloodClipper(spread),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: vibe.fundo),
            // A textura do papel, somada à cor.
            Image.asset(
              OnboardingPrints.groundNight,
              fit: BoxFit.cover,
              color: vibe.fundo,
              colorBlendMode: BlendMode.plus,
              gaplessPlayback: true,
              excludeFromSemantics: true,
            ),
            CustomPaint(painter: _Rays(vibe.traco, animation)),
          ],
        ),
      ),
    );
  }
}

/// Centro da explosão, na altura da caixa.
Offset _burstOrigin(Size size) => Offset(size.width / 2, size.height * 0.54);

Path _floodPath(Size size, double t, double extra) {
  if (t <= 0) return Path();
  if (t >= 1) return Path()..addRect(Offset.zero & size);
  final origin = _burstOrigin(size);
  final radius = t * (size.bottomRight(Offset.zero) - origin).distance * 1.12;
  const steps = 120;
  return Path()..addPolygon([
    for (var i = 0; i < steps; i++)
      origin +
          Offset.fromDirection(
            i / steps * math.pi * 2,
            // O ruído fecha a volta: a última ponta encosta na primeira.
            radius *
                    (1 +
                        0.09 *
                            TornContour.at(
                              91,
                              (i < steps / 2 ? i : steps - i) * 6.0,
                            )) +
                extra * (1 + 0.5 * TornContour.noise(17, i / 2)),
          ),
  ], true);
}

class _FloodClipper extends CustomClipper<Path> {
  final Animation<double> spread;

  _FloodClipper(this.spread) : super(reclip: spread);

  @override
  Path getClip(Size size) => _floodPath(size, spread.value, 0);

  @override
  bool shouldReclip(_FloodClipper old) => old.spread != spread;
}

class _FloodRim extends CustomPainter {
  final Animation<double> spread;

  _FloodRim(this.spread) : super(repaint: spread);

  @override
  void paint(Canvas canvas, Size size) {
    if (spread.value <= 0 || spread.value >= 1) return;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawPath(
        _floodPath(size, spread.value, 14),
        Paint()..color = TornEdge.paper,
      );
  }

  @override
  bool shouldRepaint(_FloodRim old) => old.spread != spread;
}

class _Rays extends CustomPainter {
  final Color color;
  final Animation<double> animation;

  _Rays(this.color, this.animation) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    const count = 14;
    const slice = math.pi * 2 / count;
    final origin = _burstOrigin(size);
    final reach = size.longestSide;
    // Giram enquanto a caixa abre e param com ela: nada de laço infinito.
    final turn = Curves.easeOutCubic.transform(animation.value) * slice * 3;

    final path = Path();
    for (var i = 0; i < count; i++) {
      path.addPolygon([
        origin,
        origin + Offset.fromDirection(turn + i * slice, reach),
        origin + Offset.fromDirection(turn + (i + 0.5) * slice, reach),
      ], true);
    }
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.42));
  }

  @override
  bool shouldRepaint(_Rays old) => old.color != color;
}

// ---------------------------------------------------------------------------
// O palco: caixa, mascote e papel picado
// ---------------------------------------------------------------------------

/// Onde cada peça está em cada instante. Só contas, sem pintura.
class _BoxPose {
  final Size size;

  /// Entrada do cartaz, de 0 a 1.
  final double intro;

  /// Milissegundos desde que mandou abrir.
  final double ms;

  _BoxPose(this.size, this.intro, double open)
    : ms = open * VibeBoxPoster.openDuration.inMilliseconds;

  /// A tampa voa / o mascote toca o chão.
  static const pop = 800;
  static const land = 1660;

  static Interval span(int start, int length, [Curve curve = Curves.linear]) {
    final total = VibeBoxPoster.openDuration.inMilliseconds;
    return Interval(start / total, (start + length) / total, curve: curve);
  }

  double _at(double start, double length, [Curve curve = Curves.linear]) =>
      curve.transform(((ms - start) / length).clamp(0.0, 1.0));

  late final double width = math.min(size.width * 0.66, size.height * 0.54);
  late final double height = width * 0.7;

  /// Profundidade da boca, vista um pouco de cima.
  late final double mouth = width * 0.17;

  /// Meio da base da caixa.
  late final Offset floor = Offset(size.width / 2, size.height * 0.9);

  /// Cai de cima e quica ao entrar.
  late final double drop =
      -(size.height + height) *
      (1 - Curves.bounceOut.transform(((intro - 0.17) / 0.43).clamp(0.0, 1.0)));

  /// Uma sacudida no fim da entrada, chamando o dedo, e o tremor crescente de
  /// quando mandam abrir.
  late final double tilt = () {
    final call = ((intro - 0.68) / 0.32).clamp(0.0, 1.0);
    final nudge = math.sin(call * math.pi * 5) * 0.05 * (1 - call);
    if (ms <= 0) return nudge;
    if (ms >= pop) return 0.0;
    final build = ms / pop;
    return math.sin(ms * 0.055) * (0.02 + 0.075 * build * build);
  }();

  /// Achata antes de soltar a tampa e estica quando ela sai.
  late final double squash = () {
    final press = _at(pop - 130, 130, Curves.easeOut);
    final release = _at(pop + 0.0, 420, Curves.elasticOut);
    return 1 - 0.16 * press * (1 - release);
  }();

  /// Encolhe atrás do mascote quando ele cai na frente.
  late final double shrink = 1 - _at(1380, 280, Curves.easeInBack);

  late final double leak = _at(200, pop - 200, Curves.easeIn);
  late final double lidFlight = _at(pop + 0.0, 760);

  // Mascote ----------------------------------------------------------------

  late final double mascotHeight = math.min(
    size.height * 0.9,
    size.width * 0.92,
  );
  bool get mascotOut => ms > pop;

  /// Na frente da caixa: da metade do salto em diante.
  bool get mascotInFront => ms >= 1340;

  late final double _rise = _at(840, 500, Curves.easeOutCubic);
  late final double _fall = _at(1340, land - 1340, Curves.easeInQuad);

  late final double mascotScale =
      0.28 + 0.27 * _rise + 0.45 * _at(1340, land - 1340, Curves.easeInOut);

  /// Altura dos pés.
  late final double mascotFeet = () {
    final inside = floor.dy - height * 0.12;
    final above = floor.dy - height - mouth - 6;
    final up = inside + (above - inside) * _rise;
    return up + (size.height * 0.93 - up) * _fall;
  }();

  /// Amassa ao cair e volta balançando.
  late final double mascotSquash = () {
    if (ms < land) return 1 + 0.12 * math.sin(_rise * math.pi);
    final settle = _at(land + 0.0, 620);
    return 1 - 0.17 * math.cos(settle * math.pi * 3) * math.pow(1 - settle, 2);
  }();
}

class _Stage extends StatelessWidget {
  final Vibe vibe;
  final Animation<double> intro;
  final Animation<double> open;

  const _Stage({required this.vibe, required this.intro, required this.open});

  @override
  Widget build(BuildContext context) {
    final mark = context.typography.displayHuge.copyWith(
      color: context.colors.ambar,
    );
    final mascot = Image.asset(
      vibe.mascote,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    );

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) => AnimatedBuilder(
          animation: Listenable.merge([intro, open]),
          child: mascot,
          builder: (context, child) {
            final pose = _BoxPose(constraints.biggest, intro.value, open.value);
            final character = pose.mascotOut
                ? Positioned(
                    left: 0,
                    right: 0,
                    top: pose.mascotFeet - pose.mascotHeight,
                    height: pose.mascotHeight,
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: Matrix4.diagonal3Values(
                        pose.mascotScale * (2 - pose.mascotSquash),
                        pose.mascotScale * pose.mascotSquash,
                        1,
                      ),
                      child: child,
                    ),
                  )
                : null;

            return Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _BoxBack(pose)),
                if (character != null && !pose.mascotInFront) character,
                CustomPaint(painter: _BoxFront(pose, mark)),
                if (character != null && pose.mascotInFront) character,
                CustomPaint(painter: _Confetti(pose, vibe.traco)),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// As medidas da caixa com a origem no meio da base, e o movimento dela.
abstract class _BoxPainter extends CustomPainter {
  final _BoxPose pose;

  const _BoxPainter(this.pose);

  double get w => pose.width;
  double get h => pose.height;
  double get d => pose.mouth;

  static const _face = PrintInks.violet;
  static final _shade = Color.lerp(_face, PrintInks.night, 0.38)!;
  static final _light = Color.lerp(_face, Colors.white, 0.22)!;

  void place(Canvas canvas) {
    canvas
      ..translate(pose.floor.dx, pose.floor.dy + pose.drop)
      ..rotate(pose.tilt)
      ..scale(
        pose.shrink * (2 - pose.squash),
        math.max(0, pose.shrink * pose.squash),
      );
  }

  Path shape(List<(double, double)> points) =>
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);

  /// Contorno de papel, como adesivo recortado: solta a caixa do fundo.
  void sticker(Canvas canvas, Path path) => canvas.drawPath(
    path,
    Paint()
      ..color = TornEdge.paper
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * 0.05,
  );

  @override
  bool shouldRepaint(_BoxPainter old) => true;
}

/// O que fica atrás do mascote: sombra e o fundo da boca.
class _BoxBack extends _BoxPainter {
  const _BoxBack(super.pose);

  @override
  void paint(Canvas canvas, Size size) {
    // Sombra no chão: some no alto da queda e fica sob o mascote depois.
    final near = (1 + pose.drop / size.height).clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.92),
        width: w * (0.5 + 0.65 * near),
        height: w * 0.12,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.42 * near),
    );
    if (pose.shrink <= 0) return;

    canvas.save();
    place(canvas);
    final mouth = shape([
      (-w * 0.5, -h),
      (-w * 0.42, -h - d),
      (w * 0.42, -h - d),
      (w * 0.5, -h),
    ]);
    sticker(canvas, mouth);
    canvas
      ..drawPath(mouth, Paint()..color = PrintInks.night)
      ..restore();
  }
}

/// A frente da caixa, a luz da fresta e a tampa.
class _BoxFront extends _BoxPainter {
  final TextStyle mark;

  const _BoxFront(super.pose, this.mark);

  @override
  void paint(Canvas canvas, Size size) {
    if (pose.shrink <= 0) return;
    canvas.save();
    place(canvas);
    _face(canvas);
    if (pose.lidFlight <= 0) _leak(canvas);
    canvas.restore();
    _lid(canvas, size);
  }

  void _face(Canvas canvas) {
    final face = shape([
      (-w * 0.5, -h),
      (w * 0.5, -h),
      (w * 0.46, 0),
      (-w * 0.46, 0),
    ]);
    sticker(canvas, face);
    canvas
      ..drawPath(face, Paint()..color = _BoxPainter._face)
      ..save()
      ..clipPath(face);

    // Retícula: os pontos engrossam para o pé, como sombra impressa.
    final ink = Paint()..color = _BoxPainter._shade;
    final step = w / 20;
    for (var row = 0; row * step < h; row++) {
      final y = -row * step;
      final radius = step * 0.62 * math.pow(1 - row * step / h, 1.3);
      for (var x = -w / 2 + (row.isOdd ? step / 2 : 0); x < w / 2; x += step) {
        canvas.drawCircle(Offset(x, y), radius.toDouble(), ink);
      }
    }
    // Sombra da aba da tampa.
    canvas
      ..drawRect(Rect.fromLTWH(-w / 2, -h, w, h * 0.07), ink)
      ..restore();

    final text = TextPainter(
      text: TextSpan(
        text: '?',
        style: mark.copyWith(fontSize: h * 0.74, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text
      ..paint(canvas, Offset(-text.width / 2, -h * 0.44 - text.height / 2))
      ..dispose();
  }

  /// Luz escapando entre a tampa e a caixa, cada vez mais forte.
  void _leak(Canvas canvas) {
    if (pose.leak <= 0) return;
    final rect = Rect.fromCenter(
      center: Offset(0, -h),
      width: w * (1.3 + 0.8 * pose.leak),
      height: h * (0.4 + 1.1 * pose.leak),
    );
    canvas
      ..drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: pose.leak),
              PrintInks.amber.withValues(alpha: 0.75 * pose.leak),
              PrintInks.amber.withValues(alpha: 0),
            ],
            stops: const [0, 0.4, 1],
          ).createShader(rect),
      )
      // A fresta em si, acesa de ponta a ponta.
      ..drawRect(
        Rect.fromLTRB(-w * 0.5, -h - _gap, w * 0.5, -h + h * 0.15),
        Paint()
          ..color = Color.lerp(
            PrintInks.amber,
            Colors.white,
            0.75,
          )!.withValues(alpha: pose.leak),
      );
  }

  /// Quanto a tampa salta a cada tremida.
  double get _gap => pose.leak * h * 0.12 * (1 + math.sin(pose.ms / 18));

  void _lid(Canvas canvas, Size size) {
    final t = pose.lidFlight;
    if (t >= 1) return;

    canvas.save();
    if (t <= 0) {
      place(canvas);
      canvas.translate(0, -h - _gap);
    } else {
      // Sobe girando e sai por cima, para o lado.
      canvas
        ..translate(
          pose.floor.dx + size.width * 0.62 * t,
          pose.floor.dy - h - size.height * (2.1 * t - 0.7 * t * t),
        )
        ..rotate(t * 5.2);
    }

    final top = shape([
      (-w * 0.55, -h * 0.05),
      (-w * 0.45, -h * 0.05 - d),
      (w * 0.45, -h * 0.05 - d),
      (w * 0.55, -h * 0.05),
    ]);
    final rim = Path()
      ..addRect(Rect.fromLTRB(-w * 0.55, -h * 0.05, w * 0.55, h * 0.13));
    sticker(canvas, top);
    sticker(canvas, rim);
    canvas
      ..drawPath(top, Paint()..color = _BoxPainter._light)
      ..drawPath(rim, Paint()..color = _BoxPainter._face)
      ..drawRect(
        Rect.fromLTRB(-w * 0.55, h * 0.09, w * 0.55, h * 0.13),
        Paint()..color = _BoxPainter._shade,
      )
      ..restore();
  }
}

/// Papel picado que sobe da caixa e cai por cima de tudo.
class _Confetti extends CustomPainter {
  final _BoxPose pose;
  final Color tint;

  const _Confetti(this.pose, this.tint);

  @override
  void paint(Canvas canvas, Size size) {
    const count = 44;
    const life = 1700.0;
    final age = (pose.ms - _BoxPose.pop) / life;
    if (age <= 0 || age >= 1) return;

    final inks = [
      TornEdge.paper,
      PrintInks.amber,
      PrintInks.ember,
      Color.lerp(tint, Colors.white, 0.35)!,
    ];
    final origin = pose.floor - Offset(0, pose.height + pose.mouth / 2);

    for (var i = 0; i < count; i++) {
      double roll(int salt) => 0.5 + 0.5 * TornContour.noise(salt, i * 7.0);
      final spread = (roll(3) - 0.5) * 2;
      final reach = 1 - math.pow(1 - age, 2.4);
      final x = origin.dx + spread * size.width * 0.78 * reach;
      final y =
          origin.dy -
          size.height * (0.45 + 0.75 * roll(11)) * 2.4 * age * (1 - age) +
          size.height * 0.5 * age * age;
      final side = 4 + 7 * roll(29);

      canvas
        ..save()
        ..translate(x, y)
        ..rotate(i + (roll(41) - 0.5) * 16 * age)
        // Vira no ar: o papel aparece de lado e volta.
        ..scale(1, 0.25 + 0.75 * math.cos(age * 13 + i).abs())
        ..drawPath(
          Path()..addPolygon([
            Offset(-side, -side * 0.5),
            Offset(side * 0.4, -side * 0.8),
            Offset(side, side * 0.3),
            Offset(-side * 0.6, side * 0.7),
          ], true),
          Paint()
            ..color = inks[i % inks.length].withValues(
              alpha: ((1 - age) * 3).clamp(0.0, 1.0),
            ),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => true;
}
