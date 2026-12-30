import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mobile/models/user/interest_model.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/graffiti/paper_motion.dart';
import 'package:mobile/widgets/graffiti/torn_paper.dart';
import 'package:mobile/widgets/onboarding/event_wall.dart';
import 'package:mobile/widgets/onboarding/interest_strip.dart';
import 'package:mobile/widgets/onboarding/onboarding_logo.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';
import 'package:mobile/widgets/onboarding/poster_parts.dart';

// ===========================================================================
// Os cartazes de texto e foto, em ordem: problema → a cidade → o seu gosto →
// (os lugares → a caixa da vibe) → o convite. Os dois do meio têm arquivo
// próprio: `places_poster.dart` e `vibe_box_poster.dart`.
//
// O Vibester é apresentado pelo que resolve, não por lista de funções. Texto e
// composição de cada cartaz mudam só aqui.
// ===========================================================================

/// Foto que ocupa o alto do cartaz e acaba num rasgo.
class _Hero extends StatelessWidget {
  final PosterScope scope;
  final String image;

  const _Hero({required this.scope, required this.image});

  @override
  Widget build(BuildContext context) {
    return PasteIn(
      animation: scope.beat(0, 620),
      turn: 0.03,
      child: TornPaper(
        seed: 7 + scope.index * 13,
        left: false,
        top: false,
        right: false,
        amplitude: 8,
        fiber: 11,
        child: ExcludeSemantics(
          child: Image.asset(
            image,
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.4),
            gaplessPlayback: true,
          ),
        ),
      ),
    );
  }
}

/// 1. O problema.
class HookPoster extends StatelessWidget {
  final PosterScope scope;

  const HookPoster({super.key, required this.scope});

  @override
  Widget build(BuildContext context) {
    return PosterSheet(
      ground: OnboardingPrints.groundNight,
      color: PrintInks.night,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _Hero(scope: scope, image: OnboardingPrints.party),
                // Segura o relógio e a marca sobre a parte clara da foto.
                const Align(
                  alignment: Alignment.topCenter,
                  child: FractionallySizedBox(
                    heightFactor: 0.34,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xD0000000), Color(0x00000000)],
                        ),
                      ),
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: AppSpacing.screen,
                        right: AppSpacing.md,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const OnboardingLogo(width: 118),
                          PosterSkip(onTap: scope.onSkip),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: AppSpacing.screenH.copyWith(top: AppSpacing.xs),
            child: PosterTitle(
              scope: scope,
              lines: const ['Sem saber', 'o que fazer', 'hoje?'],
              accent: 2,
            ),
          ),
          SafeArea(
            top: false,
            child: PosterFooter(scope: scope, cta: 'Bora'),
          ),
        ],
      ),
    );
  }
}

/// 2. A cidade inteira num muro.
class CityPoster extends StatelessWidget {
  final PosterScope scope;

  const CityPoster({super.key, required this.scope});

  @override
  Widget build(BuildContext context) {
    return PosterSheet(
      ground: OnboardingPrints.groundAmber,
      color: PrintInks.amber,
      darkInk: true,
      builder: (context) => SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: PosterSkip(onTap: scope.onSkip),
              ),
            ),
            Padding(
              padding: AppSpacing.screenH,
              child: PosterTitle(
                scope: scope,
                lines: const ['Tudo que', 'rola na cidade'],
                start: 120,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.md,
              ),
              child: PosterFade(
                animation: scope.beat(420, 420),
                child: Text(
                  'Hoje, amanhã e no fim de semana.',
                  style: context.typography.titleSmall.copyWith(
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
            ),
            Expanded(child: EventWall(scope: scope)),
            PosterFooter(scope: scope, cta: 'Próximo'),
          ],
        ),
      ),
    );
  }
}

/// 3. O gosto de cada um.
class TastePoster extends StatelessWidget {
  final PosterScope scope;

  /// Ids marcados.
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  const TastePoster({
    super.key,
    required this.scope,
    required this.selected,
    required this.onToggle,
  });

  /// Quanto cada tira cobre da anterior.
  static const _overlap = 8.0;

  /// Abaixo disto a tira fica pequena para o dedo, e a lista passa a rolar.
  static const _minStep = 48.0;

  @override
  Widget build(BuildContext context) {
    return PosterSheet(
      ground: OnboardingPrints.groundNight,
      color: PrintInks.night,
      builder: (context) => SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: PosterSkip(onTap: scope.onSkip),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                0,
                AppSpacing.screen,
                AppSpacing.md,
              ),
              child: PosterTitle(
                scope: scope,
                lines: const ['O que você', 'curte?'],
                accent: 1,
                size: 58,
                start: 120,
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final count = defaultInterests.length;
                  final step = math.max(
                    _minStep,
                    math.min(84.0, (constraints.maxHeight - _overlap) / count),
                  );
                  return SingleChildScrollView(
                    child: SizedBox(
                      height: step * count + _overlap,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (final (i, interest) in defaultInterests.indexed)
                            _strip(i, interest, step),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            PosterFooter(
              scope: scope,
              cta: 'Continuar',
              note: switch (selected.length) {
                0 => 'Pode escolher depois',
                1 => '1 escolhido',
                final n => '$n escolhidos',
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _strip(int i, Interest interest, double step) {
    final fromLeft = i.isOdd;
    return Positioned(
      left: fromLeft ? -8 : 8,
      right: fromLeft ? 8 : -8,
      top: step * i,
      height: step + _overlap,
      child: PasteIn(
        animation: scope.beat(260 + i * 85, 520),
        hinge: fromLeft ? Alignment.centerLeft : Alignment.centerRight,
        child: InterestStrip(
          interest: interest,
          selected: selected.contains(interest.id),
          onTap: () => onToggle(interest.id),
          seed: 40 + i * 9,
          inset: EdgeInsets.only(
            left: fromLeft ? 28 : 16,
            right: fromLeft ? 16 : 28,
          ),
        ),
      ),
    );
  }
}

/// 6. O convite. O texto avisa o motivo antes de o sistema pedir a localização.
class InvitePoster extends StatelessWidget {
  final PosterScope scope;

  /// Esperando a resposta sobre a localização.
  final bool busy;

  const InvitePoster({super.key, required this.scope, this.busy = false});

  @override
  Widget build(BuildContext context) {
    return PosterSheet(
      ground: OnboardingPrints.groundEmber,
      color: PrintInks.ember,
      darkInk: true,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Hero(scope: scope, image: OnboardingPrints.friends),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PosterTitle(
                  scope: scope,
                  lines: const ['Seu rolê', 'começa aqui'],
                  size: 72,
                ),
                const SizedBox(height: AppSpacing.md),
                PosterFade(
                  animation: scope.beat(460, 420),
                  child: Text(
                    'Com a sua localização, a gente mostra o que tá perto.',
                    style: context.typography.titleMedium.copyWith(
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: PosterFooter(
              scope: scope,
              cta: 'Começar a explorar',
              busy: busy,
            ),
          ),
        ],
      ),
    );
  }
}
