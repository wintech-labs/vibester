import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/providers/events/events_list_provider.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/graffiti/paper_motion.dart';
import 'package:mobile/widgets/graffiti/halftone_photo.dart';
import 'package:mobile/widgets/graffiti/torn_paper.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';
import 'package:mobile/widgets/onboarding/poster_parts.dart';
import 'package:provider/provider.dart';

/// O muro da cidade: até seis cartazes colados um por cima do outro.
///
/// Cada um é um evento de verdade, com nome, dia e hora. Onde falta evento, o
/// cartaz mostra só o tipo de rolê, sem data: a composição fica de pé e nada é
/// inventado.
class EventWall extends StatelessWidget {
  final PosterScope scope;

  const EventWall({super.key, required this.scope});

  /// Posições no aparelho de referência, em pares por fileira.
  static const _width = 390.0;
  static const _rowHeights = [176.0, 302.0, 446.0];
  static const _spots = [
    _Spot(Rect.fromLTWH(-12, 4, 230, 172), -0.035, 26, 'Show ao vivo'),
    _Spot(Rect.fromLTWH(196, 0, 210, 158), 0.035, 20, 'Festa'),
    _Spot(Rect.fromLTWH(-14, 154, 190, 158), 0.026, 28, 'Jantar'),
    _Spot(Rect.fromLTWH(152, 140, 260, 158), -0.026, 26, 'Happy hour'),
    _Spot(Rect.fromLTWH(-12, 310, 260, 132), -0.026, 26, 'Rooftop'),
    _Spot(Rect.fromLTWH(214, 295, 200, 150), 0.035, 24, 'Drinks'),
  ];

  /// Tinta da foto de evento em cada lugar, a mesma do cartaz pronto.
  static const _inks = [
    (PrintInks.navy, PrintInks.violet),
    (PrintInks.night, PrintInks.ember),
    (PrintInks.night, PrintInks.ember),
    (PrintInks.navy, PrintInks.amber),
    (PrintInks.navy, PrintInks.amber),
    (PrintInks.navy, PrintInks.violet),
  ];

  static List<EventModel> _pick(List<EventModel> events) {
    final upcoming = events.where((e) => e.isUpcoming).toList()
      ..sort((a, b) => a.dataDoEvento.compareTo(b.dataDoEvento));
    return upcoming.take(_spots.length).toList();
  }

  @override
  Widget build(BuildContext context) {
    final events = _pick(
      context.select<EventsListProvider, List<EventModel>>((p) => p.events),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final rows = height >= 340 ? 3 : (height >= 190 ? 2 : 1);
        final sx = constraints.maxWidth / _width;
        final sy = height / _rowHeights[rows - 1];

        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < rows * 2; i++)
                Positioned(
                  left: _spots[i].rect.left * sx,
                  top: _spots[i].rect.top * sy,
                  width: _spots[i].rect.width * sx,
                  height: _spots[i].rect.height * sy,
                  child: PasteIn(
                    animation: scope.beat(340 + i * 110, 560),
                    turn: _spots[i].turn * -5,
                    child: Transform.rotate(
                      angle: _spots[i].turn,
                      child: _WallPoster(
                        index: i,
                        spot: _spots[i],
                        covered: i < (rows - 1) * 2,
                        event: i < events.length ? events[i] : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Spot {
  final Rect rect;
  final double turn;

  /// Margem do texto: maior em quem vaza pela esquerda da tela.
  final double inset;

  /// O que o cartaz diz quando não há evento para ele.
  final String kind;

  const _Spot(this.rect, this.turn, this.inset, this.kind);
}

class _WallPoster extends StatelessWidget {
  final int index;
  final _Spot spot;

  /// Outro cartaz passa por cima do pé deste.
  final bool covered;
  final EventModel? event;

  const _WallPoster({
    required this.index,
    required this.spot,
    required this.covered,
    this.event,
  });

  @override
  Widget build(BuildContext context) {
    final event = this.event;
    final print = Image.asset(
      OnboardingPrints.wall(index),
      fit: BoxFit.cover,
      gaplessPlayback: true,
    );
    final (dark, light) = EventWall._inks[index];

    return MergeSemantics(
      child: TornPaper(
        seed: 40 + index * 17,
        child: Stack(
          fit: StackFit.expand,
          children: [
            event == null
                ? print
                : HalftonePhoto(
                    source: event.imageUrl,
                    dark: dark,
                    light: light,
                    fallback: print,
                  ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.2, 0.66, 1],
                  colors: [
                    Color(0x000C0910),
                    Color(0xD90C0910),
                    Color(0xF20C0910),
                  ],
                ),
              ),
            ),
            Padding(
              // As fileiras de cima têm o pé coberto pela seguinte.
              padding: EdgeInsets.fromLTRB(
                spot.inset,
                12,
                // Quem vaza pela direita recua o que ficou fora da tela.
                math.max(24, spot.rect.right - EventWall._width + 22),
                covered ? 34 : 20,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: FitText(
                      event?.titulo ?? spot.kind,
                      maxLines: 2,
                      style: context.typography.headlineMedium.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (event != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      '${event.dayLabel}, ${event.timeLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typography.labelMedium.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
