import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/providers/place/place_list_provider.dart';
import 'package:mobile/providers/safety/block_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/feed_mix.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/feed/feed_shapes.dart';
import 'package:mobile/widgets/feed/place_facts.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:provider/provider.dart';

/// Um lugar com cara de post, visto pelas fotos de quem postou de lá. A
/// palavra "Sugestão" fica à vista: não é post de ninguém.
class PlaceSpotlightView extends StatelessWidget {
  final PlaceSpotlight spotlight;
  final LatLng? userPosition;

  const PlaceSpotlightView({
    super.key,
    required this.spotlight,
    this.userPosition,
  });

  /// Até três fotos, de pessoas não bloqueadas.
  List<String> _photos(BlockProvider blocks) => [
    for (final post in spotlight.posts)
      if (!blocks.isBlocked(post.userId)) post.imagensUrls.first,
  ].take(3).toList();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    final place = spotlight.place;
    final photos = _photos(context.watch<BlockProvider>());
    if (photos.isEmpty) return const SizedBox.shrink();
    final facts = placeFacts(
      place,
      meters: metersBetween(userPosition, place),
    );

    void open() => Navigator.pushNamed(
      context,
      AppRoutes.placeDetail,
      arguments: place.id,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: feedTextInset),
          child: Row(
            children: [
              Expanded(
                child: VibesterPressable(
                  borderRadius: AppRadius.smAll,
                  onTap: open,
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: feedThumbRadius,
                        child: VibesterImage(
                          source: place.profileImage,
                          width: 36,
                          height: 36,
                          placeholderIcon: Icons.storefront_outlined,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              place.nome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type.titleSmall.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            Text(
                              'Sugestão: você curte '
                              '${spotlight.interest.label.toLowerCase()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type.meta.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _SaveButton(place: place),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: feedPhotoInset),
          child: Semantics(
            button: true,
            label: 'Abrir ${place.nome}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: open,
              child: ClipRRect(
                borderRadius: feedPhotoRadius,
                child: AspectRatio(
                  aspectRatio: 5 / 4,
                  child: _Mosaic(
                    photos: photos,
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            feedTextInset,
            AppSpacing.md,
            feedTextInset,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (facts.isNotEmpty)
                Text(
                  facts,
                  style: type.titleSmall.copyWith(color: colors.textPrimary),
                ),
              Text(
                'Fotos de quem postou de lá',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: type.bodyMedium.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Uma foto inteira, duas lado a lado, ou uma grande e duas pequenas.
class _Mosaic extends StatelessWidget {
  final List<String> photos;

  const _Mosaic({required this.photos});

  @override
  Widget build(BuildContext context) {
    Widget photo(int i) => VibesterImage(
      source: photos[i],
      width: double.infinity,
      height: double.infinity,
      placeholderIcon: Icons.storefront_outlined,
    );

    if (photos.length == 1) return photo(0);
    return Row(
      children: [
        Expanded(flex: photos.length == 2 ? 1 : 2, child: photo(0)),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: photos.length == 2
              ? photo(1)
              : Column(
                  children: [
                    Expanded(child: photo(1)),
                    const SizedBox(height: AppSpacing.xs),
                    Expanded(child: photo(2)),
                  ],
                ),
        ),
      ],
    );
  }
}

class _SaveButton extends StatelessWidget {
  final PlaceModel place;

  const _SaveButton({required this.place});

  @override
  Widget build(BuildContext context) {
    // Lê da lista, e não de [place]: um refresh troca os objetos.
    final saved = context.select<PlaceListProvider, bool>(
      (p) => p.places.any((other) => other.id == place.id && other.isFavorite),
    );

    return IconButton(
      constraints: const BoxConstraints(minWidth: 52, minHeight: 44),
      tooltip: saved ? 'Tirar dos salvos' : 'Salvar lugar',
      isSelected: saved,
      color: context.colors.textPrimary,
      icon: Icon(
        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
      ),
      onPressed: () =>
          context.read<PlaceListProvider>().toggleFavorite(place.nome),
    );
  }
}
