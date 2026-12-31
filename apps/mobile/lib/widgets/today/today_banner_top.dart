import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/today_top.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/vibester_skeleton.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:mobile/widgets/today/today_top.dart';
import 'package:mobile/widgets/today/today_top_parts.dart';

/// Topo A, "A faixa": o mascote se debruça numa faixa de rua que traz a
/// resposta. Brasa quando tem rolê agora, âmbar quando é mais tarde, apagada
/// quando não tem.
class TodayBannerTop extends StatelessWidget {
  final TodayTopData data;
  final TodayEntrance entrance;
  final VoidCallback onRetry;

  const TodayBannerTop({
    super.key,
    required this.data,
    required this.entrance,
    required this.onRetry,
  });

  /// Altura mínima acima da faixa, e quanto dela o mascote ocupa.
  static const _stageHeight = 116.0;
  static const _mascotAbove = 112.0;
  static const _mascotAboveNarrow = 93.0;

  /// Lado da caixa do mascote, em volta de onde ele se debruça.
  static const _mascotSlot = 156.0;
  static const _mascotSlotNarrow = 130.0;
  static const _mascotRight = 34.0;
  static const _mascotRightNarrow = 30.0;

  /// O arquivo e o tamanho com que [pose] é desenhada aqui.
  static (String, Size) mascotFor(BuildContext context, MascotPose pose) => (
    pose.bannerAsset ?? pose.asset,
    Size.square(_above(context) / pose.aboveBanner),
  );

  static double _above(BuildContext context) =>
      isNarrowTop(context) ? _mascotAboveNarrow : _mascotAbove;

  @override
  Widget build(BuildContext context) {
    final narrow = isNarrowTop(context);
    final slot = narrow ? _mascotSlotNarrow : _mascotSlot;
    final right = narrow ? _mascotRightNarrow : _mascotRight;
    final pose = data.pose;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ClipRect(
        clipper: const _BelowOnly(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                if (pose != null)
                  Positioned(
                    right: right,
                    bottom: 0,
                    width: slot,
                    height: 0,
                    child: _mascot(context, pose),
                  ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _stageHeight),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.md,
                      // O texto para onde o mascote começa.
                      right + slot - (narrow ? 0 : AppSpacing.md),
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TodayStamp(data.date, stacked: true),
                        const SizedBox(height: AppSpacing.sm),
                        if (pose == null)
                          const VibesterSkeleton(height: 20)
                        else
                          // Coluna estreita: acima do teto as palavras
                          // quebrariam no meio.
                          MediaQuery.withClampedTextScaling(
                            maxScaleFactor: maxSpeechScale,
                            child: TypedText(
                              data.speechFor(TodayTopVariant.banner),
                              entrance: entrance,
                              style: context.typography.titleLarge.copyWith(
                                color: context.colors.textPrimary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const Positioned(
                  top: AppSpacing.xs,
                  right: AppSpacing.screen,
                  child: TodayBell(),
                ),
              ],
            ),
            _Banner(data: data, onRetry: onRetry),
          ],
        ),
      ),
    );
  }

  /// Sai de trás da faixa: ela é pintada depois e cobre as pernas.
  Widget _mascot(BuildContext context, MascotPose pose) {
    final above = _above(context);
    final (asset, size) = mascotFor(context, pose);
    final side = size.width;
    return OverflowBox(
      alignment: Alignment.topCenter,
      minWidth: side,
      maxWidth: side,
      minHeight: side,
      maxHeight: side,
      child: AnimatedBuilder(
        animation: entrance.progress,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, -above * entrance.arrival),
          child: child,
        ),
        child: TodayMascot(key: ValueKey(pose.asset), asset: asset, size: size),
      ),
    );
  }
}

/// Corta só embaixo da faixa, por onde as pernas do mascote vazariam. Em cima
/// a chama pode passar do topo no impulso da chegada.
class _BelowOnly extends CustomClipper<Rect> {
  const _BelowOnly();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, -AppSpacing.xxl, size.width, size.height);

  @override
  bool shouldReclip(_BelowOnly old) => false;
}

class _Banner extends StatelessWidget {
  final TodayTopData data;
  final VoidCallback onRetry;

  const _Banner({required this.data, required this.onRetry});

  ({String title, String detail}) get _copy {
    final next = data.next;
    final emptyFilter = data.emptyFilterLabel;

    switch (data.situation) {
      case TodaySituation.now:
        final n = data.nowCount;
        return (
          title: n == 1 ? '1 rolê agora' : '$n rolês agora',
          detail: data.laterCount > 0 && next != null
              ? 'Mais ${data.laterCount} hoje. '
                    'O próximo é ${atTime(next)}.'
              : 'Por hoje é isso.',
        );
      case TodaySituation.later:
        final n = data.laterCount;
        return (
          title: n == 1 ? '1 rolê hoje' : '$n rolês hoje',
          detail: n == 1
              ? 'Começa ${atTime(next!)}.'
              : 'O primeiro começa ${atTime(next!)}.',
        );
      case TodaySituation.nothing:
        final event = '${next!.titulo}, ${atTime(next)}';
        return emptyFilter == null
            ? (title: '${next.dayLabel} tem', detail: event)
            : (title: emptyFilter, detail: '${next.dayLabel} tem $event');
      case TodaySituation.emptyWeek:
        return emptyFilter == null
            ? (
                title: 'Nada marcado',
                detail: data.hotPlace == null
                    ? 'Nem hoje, nem nos próximos dias.'
                    : 'Dá uma olhada nos lugares em alta.',
              )
            : (title: emptyFilter, detail: 'Nem nos próximos dias.');
      case TodaySituation.failed || TodaySituation.loading:
        return (title: 'Não carregou', detail: 'Tentar de novo');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    final fill = switch (data.situation) {
      TodaySituation.now => colors.brasa,
      TodaySituation.later => colors.ambar,
      _ => colors.surfaceRaised,
    };
    final lit = fill != colors.surfaceRaised;
    final ink = lit ? colors.onFill(fill) : colors.textPrimary;
    final titleStyle = type.displayLarge.copyWith(fontSize: 52, color: ink);
    final detailStyle = type.labelLarge.copyWith(
      height: 1.3,
      color: lit ? ink : colors.textSecondary,
    );

    final Widget content;
    if (data.situation == TodaySituation.loading) {
      // As caixas têm a altura das duas linhas que vão chegar.
      final scaler = MediaQuery.textScalerOf(context);
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FractionallySizedBox(
            widthFactor: 0.86,
            child: VibesterSkeleton(
              height:
                  scaler
                      .clamp(maxScaleFactor: maxSpeechScale)
                      .scale(titleStyle.fontSize!) *
                  titleStyle.height!,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          FractionallySizedBox(
            widthFactor: 0.62,
            child: VibesterSkeleton(
              height: scaler.scale(detailStyle.fontSize!) * detailStyle.height!,
            ),
          ),
        ],
      );
    } else {
      final copy = _copy;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            // Uma linha sempre. Só o aviso do filtro, que leva o nome da
            // categoria, pode usar duas, num corpo menor.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: maxSpeechScale,
              child: FitText(
                copy.title,
                fill: true,
                maxLines: data.emptyFilterLabel == null ? 1 : 2,
                style: data.emptyFilterLabel == null
                    ? titleStyle
                    : titleStyle.copyWith(fontSize: 36),
              ),
            ),
          ),
          if (data.situation == TodaySituation.failed)
            _Retry(label: copy.detail, onTap: onRetry)
          else ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              copy.detail,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: detailStyle,
            ),
          ],
        ],
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        border: lit
            ? null
            : Border.symmetric(horizontal: BorderSide(color: colors.outline)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
          vertical: AppSpacing.md,
        ),
        child: content,
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _Retry({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        child: VibesterPressable(
          onTap: onTap,
          borderRadius: AppRadius.smAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.refresh_rounded, size: 20, color: colors.accentText),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    label,
                    style: context.typography.labelLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
