import 'package:flutter/material.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/common/block_title.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// Trilho dos lugares favoritos de um perfil, do mais recente para o mais
/// antigo. Some enquanto não há nenhum: o cartão da vibe já convida a favoritar.
class FavoritePlacesRail extends StatelessWidget {
  /// Do mais antigo para o mais novo, como ficam guardados.
  final List<PlaceModel> places;

  /// Nulo no perfil dos outros: a lista completa é só da própria pessoa.
  final VoidCallback? onSeeAll;

  const FavoritePlacesRail({super.key, required this.places, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final favorites = places.reversed.toList();
    if (favorites.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.screen),
            child: SizedBox(
              height: 44,
              child: Row(
                children: [
                  const Expanded(child: BlockTitle('Lugares favoritos')),
                  if (onSeeAll != null)
                    VibesterPressable(
                      onTap: onSeeAll,
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screen,
                        ),
                        child: Text(
                          'Ver tudo',
                          style: context.typography.labelLarge.copyWith(
                            color: context.colors.accentText,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            // Logo, folga e uma linha de nome, no aumento de fonte do sistema.
            height:
                _FavoritePlace.logo +
                AppSpacing.sm +
                MediaQuery.textScalerOf(context).scale(20),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: AppSpacing.screenH,
              itemCount: favorites.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, i) => _FavoritePlace(favorites[i]),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoritePlace extends StatelessWidget {
  final PlaceModel place;

  const _FavoritePlace(this.place);

  static const double logo = 60;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      child: VibesterPressable(
        onTap: () {
          if (place.id == null) return;
          Navigator.pushNamed(
            context,
            AppRoutes.placeDetail,
            arguments: place.id,
          );
        },
        child: SizedBox(
          width: 68,
          child: Column(
            children: [
              Container(
                width: logo,
                height: logo,
                clipBehavior: Clip.antiAlias,
                foregroundDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.outline),
                ),
                decoration: const BoxDecoration(shape: BoxShape.circle),
                child: VibesterImage(
                  source: place.profileImage,
                  placeholderIcon: Icons.storefront_outlined,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                place.nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typography.meta.copyWith(
                  fontSize: 13,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
