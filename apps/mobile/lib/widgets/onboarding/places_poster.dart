import 'package:flutter/material.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/common/block_title.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/common/vibester_skeleton.dart';
import 'package:mobile/widgets/graffiti/paper_motion.dart';
import 'package:mobile/widgets/graffiti/torn_paper.dart';
import 'package:mobile/widgets/onboarding/onboarding_prints.dart';
import 'package:mobile/widgets/onboarding/poster_parts.dart';

/// 4. Os lugares: um muro de adesivos com o que combina com o gosto marcado.
/// Três escolhidos viram favoritos, e deles sai a vibe.
class PlacesPoster extends StatelessWidget {
  final PosterScope scope;
  final bool loading;

  /// Combinam com os interesses, e o resto da cidade.
  final List<PlaceModel> matches;
  final List<PlaceModel> others;

  final List<PlaceModel> picks;

  /// Tentou marcar além de [goal].
  final bool tooMany;
  final ValueChanged<PlaceModel> onPick;
  final VoidCallback onRetry;

  const PlacesPoster({
    super.key,
    required this.scope,
    required this.loading,
    required this.matches,
    required this.others,
    required this.picks,
    required this.tooMany,
    required this.onPick,
    required this.onRetry,
  });

  static const goal = 3;

  /// Com menos opções que isto a escolha seria forçada, e entra o resto da
  /// cidade. Parques e Carros, por exemplo, quase não têm lugar cadastrado.
  static const _fewMatches = 6;

  static bool enough(List<PlaceModel>? places) =>
      places == null || places.length >= goal;

  /// Tudo o que aparece no muro.
  static List<PlaceModel> shown(
    List<PlaceModel> matches,
    List<PlaceModel> others,
  ) => [...matches, if (matches.length < _fewMatches) ...others];

  @override
  Widget build(BuildContext context) {
    final failed = !loading && matches.length + others.length < goal;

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
                lines: const ['Escolhe 3', 'lugares'],
                accent: 0,
                size: 58,
                start: 120,
              ),
            ),
            Expanded(
              child: PosterFade(
                animation: scope.beat(300, 420),
                child: failed ? _Failed(onRetry: onRetry) : _wall(context),
              ),
            ),
            PosterFooter(
              scope: scope,
              cta: failed ? 'Continuar' : 'Descobrir minha vibe',
              note: failed || loading
                  ? null
                  : tooMany
                  ? 'Desmarca um pra trocar'
                  : '${picks.length} de $goal',
            ),
          ],
        ),
      ),
    );
  }

  Widget _wall(BuildContext context) {
    const columns = 3;
    const gap = AppSpacing.md;
    final nameHeight = MediaQuery.textScalerOf(context).scale(13) * 1.3 * 2;

    return LayoutBuilder(
      builder: (context, constraints) {
        final side =
            (constraints.maxWidth -
                AppSpacing.screen * 2 -
                gap * (columns - 1)) /
            columns;
        final grid = SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: gap,
          mainAxisSpacing: gap,
          mainAxisExtent: side + AppSpacing.xs + nameHeight,
        );

        Widget section(List<PlaceModel> places, int from) => SliverPadding(
          padding: AppSpacing.screenH,
          sliver: SliverGrid.builder(
            gridDelegate: grid,
            itemCount: places.length,
            itemBuilder: (_, i) => _tile(places[i], from + i, side),
          ),
        );

        if (loading) {
          return GridView.builder(
            padding: AppSpacing.screenH,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: grid,
            itemCount: columns * 3,
            itemBuilder: (_, _) => Align(
              alignment: Alignment.topCenter,
              child: SizedBox.square(
                dimension: side,
                child: const VibesterSkeleton(),
              ),
            ),
          );
        }

        return CustomScrollView(
          slivers: [
            // Os giros dos adesivos passam um pouco da caixa.
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xs)),
            if (matches.isNotEmpty) section(matches, 0),
            if (matches.length < _fewMatches) ...[
              if (matches.isNotEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.lg,
                      AppSpacing.screen,
                      AppSpacing.md,
                    ),
                    child: BlockTitle('Mais da cidade'),
                  ),
                ),
              section(others, matches.length),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
          ],
        );
      },
    );
  }

  Widget _tile(PlaceModel place, int i, double side) {
    final order = picks.indexOf(place);
    return PasteIn(
      key: ValueKey(place.id ?? place.nome),
      // Só a primeira tela entra em sequência; o resto já está colado.
      animation: scope.beat(320 + (i < 12 ? i : 12) * 45, 480),
      turn: i.isEven ? 0.06 : -0.06,
      child: _PlaceSticker(
        place: place,
        side: side,
        seed: 60 + i * 7,
        order: order < 0 ? null : order + 1,
        dimmed: order < 0 && picks.length >= goal,
        onTap: () => onPick(place),
      ),
    );
  }
}

/// Um lugar: o logotipo num pedaço de papel e o nome embaixo. O logo fica nas
/// cores dele, que é por onde a pessoa reconhece o lugar.
class _PlaceSticker extends StatelessWidget {
  final PlaceModel place;
  final double side;
  final int seed;

  /// Posição entre os escolhidos, ou nulo.
  final int? order;
  final bool dimmed;
  final VoidCallback onTap;

  const _PlaceSticker({
    required this.place,
    required this.side,
    required this.seed,
    required this.order,
    required this.dimmed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final picked = order != null;
    final tilt = (seed % 5 - 2) * 0.012;

    return Semantics(
      button: true,
      checked: picked,
      label: place.nome,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: dimmed ? 0.42 : 1,
          duration: context.adaptiveMotion(AppMotion.normal),
          child: Column(
            children: [
              AnimatedScale(
                scale: picked ? 1 : 0.94,
                duration: context.adaptiveMotion(AppMotion.slow),
                curve: AppMotion.emphasis,
                child: Transform.rotate(
                  angle: tilt,
                  child: SizedBox.square(
                    dimension: side,
                    child: Stack(
                      clipBehavior: Clip.none,
                      fit: StackFit.expand,
                      children: [
                        TornPaper(
                          seed: seed,
                          amplitude: 1.6,
                          fiber: 3,
                          child: VibesterImage(
                            source: place.profileImage,
                            placeholderIcon: Icons.storefront_outlined,
                          ),
                        ),
                        Positioned(
                          top: -4,
                          right: -4,
                          child: AnimatedScale(
                            scale: picked ? 1 : 0,
                            duration: context.adaptiveMotion(AppMotion.slow),
                            curve: picked ? AppMotion.emphasis : AppMotion.exit,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.ambar,
                                border: Border.all(
                                  color: PrintInks.night,
                                  width: 3,
                                ),
                              ),
                              child: SizedBox.square(
                                dimension: 32,
                                child: Center(
                                  child: MediaQuery.withNoTextScaling(
                                    child: FitText(
                                      '${order ?? ''}',
                                      style: context.typography.sticker
                                          .copyWith(color: colors.onAmbar),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Expanded(
                child: Text(
                  place.nome,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: context.typography.labelSmall.copyWith(
                    fontSize: 13,
                    height: 1.25,
                    letterSpacing: 0,
                    color: picked ? colors.ambar : colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  final VoidCallback onRetry;

  const _Failed({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.screenH,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Não deu pra carregar os lugares agora. Você pode favoritar depois, '
            'e a sua vibe aparece no perfil.',
            style: context.typography.titleSmall.copyWith(
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          VibesterButton(
            label: 'Tentar de novo',
            variant: VibesterButtonVariant.outline,
            compact: true,
            expand: false,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
