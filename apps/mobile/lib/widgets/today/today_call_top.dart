import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/today_top.dart';
import 'package:mobile/widgets/common/vibester_skeleton.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:mobile/widgets/today/today_top.dart';
import 'package:mobile/widgets/today/today_top_parts.dart';

/// Topo B, "Ele te chama": o mascote fala e indica um rolê. O balão inteiro é
/// o botão que abre esse rolê.
class TodayCallTop extends StatelessWidget {
  final TodayTopData data;
  final TodayEntrance entrance;
  final VoidCallback onRetry;

  const TodayCallTop({
    super.key,
    required this.data,
    required this.entrance,
    required this.onRetry,
  });

  static const _sceneHeight = 162.0;
  static const _mascot = Size(128, 158);
  static const _mascotNarrow = Size(92, 158);

  /// Respiros verticais do balão: em volta e no fio que separa a fala do rolê.
  static const _bubblePadding = AppSpacing.sm;
  static const _ruleHeight = AppSpacing.md + AppSpacing.xxs;

  /// O arquivo e o tamanho com que [pose] é desenhada aqui.
  static (String, Size) mascotFor(BuildContext context, MascotPose pose) =>
      (pose.asset, isNarrowTop(context) ? _mascotNarrow : _mascot);

  /// Altura do balão cheio: fala e nome em duas linhas, hora e lugar em uma
  /// cada. O esqueleto e o balão reservam a mesma, para a tela não pular
  /// quando os dados chegam.
  static double _reserved(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final type = context.typography;
    double line(TextStyle style, [TextScaler? own]) =>
        (own ?? scaler).scale(style.fontSize!) * style.height!;

    return math.max(
      _sceneHeight,
      _bubblePadding * 2 +
          _ruleHeight +
          line(
                type.headlineLarge,
                scaler.clamp(maxScaleFactor: maxSpeechScale),
              ) *
              2 +
          line(type.titleMedium) * 2 +
          line(type.meta) * 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pose = data.pose;
    final size = isNarrowTop(context) ? _mascotNarrow : _mascot;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: TodayStamp(data.date)),
              const TodayBell(),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (pose == null)
                SizedBox(width: size.width)
              else
                AnimatedBuilder(
                  animation: entrance.progress,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(
                      (entrance.arrival - 1) * (size.width + AppSpacing.screen),
                      0,
                    ),
                    child: Transform.rotate(
                      angle: entrance.sway,
                      alignment: Alignment.bottomCenter,
                      child: child,
                    ),
                  ),
                  child: TodayMascot(
                    key: ValueKey(pose.asset),
                    asset: pose.asset,
                    size: size,
                  ),
                ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: _reserved(context)),
                  child: pose == null
                      ? const _BubbleSkeleton()
                      : AnimatedBuilder(
                          animation: entrance.progress,
                          builder: (context, child) => Opacity(
                            opacity: entrance.bubble,
                            child: Transform.scale(
                              // Cresce a partir do bico, de onde a fala sai.
                              alignment: Alignment.centerLeft,
                              scale:
                                  AppMotion.scaleDetailEnter +
                                  (1 - AppMotion.scaleDetailEnter) *
                                      entrance.bubble,
                              child: child,
                            ),
                          ),
                          child: _Bubble(
                            data: data,
                            entrance: entrance,
                            onRetry: onRetry,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Para onde o balão leva.
typedef _Target = ({
  String title,
  String? detail,
  String? place,
  IconData icon,
  VoidCallback onTap,
});

class _Bubble extends StatelessWidget {
  final TodayTopData data;
  final TodayEntrance entrance;
  final VoidCallback onRetry;

  const _Bubble({
    required this.data,
    required this.entrance,
    required this.onRetry,
  });

  _Target? _target(BuildContext context) {
    if (data.situation == TodaySituation.failed) {
      return (
        title: 'Tentar de novo',
        detail: null,
        place: null,
        icon: Icons.refresh_rounded,
        onTap: onRetry,
      );
    }

    final event = data.featured;
    if (event != null) {
      final when = event.isHappeningNow
          ? 'Rolando agora'
          : data.situation == TodaySituation.now && event.isToday
          ? 'Depois, ${atTime(event)}'
          : '${event.dayLabel}, ${atTime(event)}';
      return (
        title: event.titulo,
        detail: when,
        place: event.localizacao.isEmpty ? null : event.placeLabel,
        icon: Icons.arrow_forward_rounded,
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.eventDetail,
          arguments: event,
        ),
      );
    }

    final place = data.hotPlace;
    if (place?.id == null) return null;
    return (
      title: place!.nome,
      detail: 'O mais cheio agora',
      place: null,
      icon: Icons.arrow_forward_rounded,
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.placeDetail,
        arguments: place.id,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    final paper = colors.textPrimary;
    final ink = colors.noturno;
    final speech = data.speechFor(TodayTopVariant.call);
    final target = _target(context);
    // Com a fonte do sistema bem aumentada cabem poucas palavras por linha: o
    // balão cresce em vez de cortar o nome do rolê.
    final large = MediaQuery.textScalerOf(context).scale(1) > maxSpeechScale;

    final detailStyle = type.meta.copyWith(color: Color.lerp(paper, ink, 0.78));

    final body = ConstrainedBox(
      constraints: BoxConstraints(minHeight: TodayCallTop._reserved(context)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: TodayCallTop._bubblePadding,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TypedFitText(
              speech,
              entrance: entrance,
              style: type.headlineLarge.copyWith(color: ink),
            ),
            if (target != null) ...[
              Divider(
                height: TodayCallTop._ruleHeight,
                thickness: AppStroke.hairline,
                color: Color.lerp(paper, ink, 0.22),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          target.title,
                          maxLines: large ? 4 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: type.titleMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        // A hora em linha própria e sem corte. Quem cede
                        // espaço é o lugar.
                        if (target.detail != null)
                          Text(target.detail!, style: detailStyle),
                        if (target.place != null)
                          Text(
                            target.place!,
                            maxLines: large ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: detailStyle,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(target.icon, size: 22, color: ink),
                ],
              ),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      button: target != null,
      // Uma parada só: a frase inteira e para onde o toque leva.
      label: [
        speech,
        if (target != null) target.title,
        ?target?.detail,
        ?target?.place,
      ].join('. '),
      onTap: target?.onTap,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -AppSpacing.xs - AppSpacing.xxs,
            // Medido de baixo: o balão cresce para cima com a fonte, e o bico
            // precisa continuar na boca dele, que está no chão.
            bottom: isNarrowTop(context) ? AppSpacing.huge : 84,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: AppSpacing.lg,
                height: AppSpacing.lg,
                decoration: BoxDecoration(
                  color: paper,
                  borderRadius: BorderRadius.circular(AppSpacing.xxs),
                ),
              ),
            ),
          ),
          VibesterPressable(
            onTap: target?.onTap,
            borderRadius: AppRadius.mdAll,
            materialColor: paper,
            pressScale: AppMotion.scalePress,
            child: body,
          ),
        ],
      ),
    );
  }
}

class _BubbleSkeleton extends StatelessWidget {
  const _BubbleSkeleton();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: context.colors.surfaceRaised,
      borderRadius: AppRadius.mdAll,
      border: Border.all(color: context.colors.hairline),
    ),
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VibesterSkeletonLines(lines: 2),
        SizedBox(height: AppSpacing.xl),
        VibesterSkeletonLines(lines: 2),
      ],
    ),
  );
}
