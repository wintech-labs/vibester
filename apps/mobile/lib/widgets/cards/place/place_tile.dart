import 'package:flutter/material.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/category_label.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/hero_tags.dart';
import 'package:mobile/utils/numbers.dart';
import 'package:mobile/utils/price_level.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/common/vibester_tag.dart';
import 'package:mobile/widgets/indicators/movement_indicator.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

enum PlaceTileVariant {
  /// Cartão vertical para trilho horizontal ("perto de você").
  rail,

  /// Linha de lista vertical, com foto quadrada à esquerda.
  row,
}

/// Card de estabelecimento.
///
/// Substitui o card anterior, que tinha 32px de padding em volta, um halo
/// âmbar embaixo da foto e o nome disputando espaço com quatro indicadores
/// empilhados. Aqui a hierarquia é explícita: **foto → nome → movimento →
/// resto**. Movimento sobe de posição porque é a informação que o produto tem
/// e ninguém mais tem — é o motivo de abrir o Vibester em vez do mapa. Ele
/// fica fora da foto: quase sempre ela é o logotipo do lugar, e texto por
/// cima de logotipo não se lê.
///
/// Distância só aparece quando a API a devolveu (depende de permissão de
/// localização); nada de "perto de você" sem dado por trás.
class PlaceTile extends StatelessWidget {
  final PlaceModel place;
  final PlaceTileVariant variant;
  final double? width;
  final VoidCallback? onTap;
  final bool hero;

  const PlaceTile({
    super.key,
    required this.place,
    this.variant = PlaceTileVariant.row,
    this.width,
    this.onTap,
    this.hero = true,
  });

  static const _corner = BorderRadius.only(
    topLeft: Radius.circular(AppRadius.md),
    topRight: Radius.circular(AppRadius.md),
    bottomRight: Radius.circular(AppRadius.md),
  );

  /// Largura padrão do cartão de trilho.
  static const double railWidth = 190;

  /// Altura que o trilho horizontal precisa reservar para um cartão de
  /// [width]: a foto quadrada mais as três linhas de texto, já no aumento de
  /// fonte que a pessoa usa no sistema.
  static double railHeight(BuildContext context, {double width = railWidth}) =>
      width +
      AppSpacing.md +
      MediaQuery.textScalerOf(context).scale(62) +
      AppSpacing.sm * 2;

  void _open(BuildContext context) {
    if (onTap != null) {
      onTap!();
      return;
    }
    if (place.id == null) return;
    Navigator.pushNamed(context, AppRoutes.placeDetail, arguments: place.id);
  }

  /// A API entrega duas fotos e nem sempre as duas. Os dois formatos mostram
  /// a foto de perfil — é ela que identifica o lugar num relance, inclusive
  /// no quadrado 1:1 do trilho "perto de você" — e o banner fica de reserva.
  String get _image =>
      place.profileImage.isNotEmpty ? place.profileImage : place.bannerImage;

  @override
  Widget build(BuildContext context) {
    return VibesterPressable(
      onTap: () => _open(context),
      pressScale: AppMotion.scalePress,
      borderRadius: _corner,
      child: switch (variant) {
        PlaceTileVariant.rail => _buildRail(context),
        PlaceTileVariant.row => _buildRow(context),
      },
    );
  }

  /// Categoria · nota (avaliações) · preço — o que existir. Uma linha de texto
  /// só, com a estrela no meio: em tela estreita ela quebra na lista e corta
  /// com reticências no trilho, que tem altura fixa.
  Widget _details(BuildContext context, {required bool full}) {
    final colors = context.colors;
    final price = full ? priceGlyph(place.nivelPrecoMedio) : '';
    final reviews = full && place.qtdAvaliacoes > 0
        ? ' (${formatCount(place.qtdAvaliacoes)})'
        : '';

    final parts = <List<InlineSpan>>[
      if (place.categoria.isNotEmpty)
        [TextSpan(text: categoryLabel(place.categoria))],
      if (place.avaliacao > 0)
        [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 3),
              child: Icon(
                Icons.star_rounded,
                size: 16,
                color: colors.textSecondary,
              ),
            ),
          ),
          TextSpan(
            text:
                '${place.avaliacao.toStringAsFixed(1).replaceAll('.', ',')}'
                '$reviews',
          ),
        ],
      if (price.isNotEmpty) [TextSpan(text: price)],
    ];

    return Text.rich(
      TextSpan(
        children: [
          for (final (i, part) in parts.indexed) ...[
            if (i > 0) const TextSpan(text: ' · '),
            ...part,
          ],
        ],
      ),
      maxLines: full ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: context.typography.meta.copyWith(color: colors.textMuted),
    );
  }

  Widget _buildRail(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    final distance = formatDistance(place.distancia);

    return SizedBox(
      width: width ?? railWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: _corner,
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  VibesterImage(
                    source: _image,
                    placeholderIcon: Icons.storefront_outlined,
                  ),
                  if (distance.isNotEmpty)
                    Positioned(
                      top: AppSpacing.sm,
                      left: AppSpacing.sm,
                      child: VibesterTag(
                        distance,
                        icon: Icons.near_me_outlined,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // Altura fixa: nome comprido corta, em vez de encolher até sumir.
          FitText(
            place.nome,
            minScale: 0.85,
            style: type.headlineSmall.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          MovimentoIndicator(nivel: place.nivelMovimento),
          const SizedBox(height: AppSpacing.xs + 2),
          _details(context, full: false),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    final distance = formatDistance(place.distancia);

    final thumb = ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(AppRadius.sm),
        topRight: Radius.circular(AppRadius.sm),
        bottomRight: Radius.circular(AppRadius.sm),
      ),
      child: SizedBox.square(
        dimension: 76,
        child: VibesterImage(
          source: _image,
          placeholderIcon: Icons.storefront_outlined,
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          hero ? Hero(tag: placeImageHeroTag(place), child: thumb) : thumb,
          const SizedBox(width: AppSpacing.md + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FitText(
                        place.nome,
                        maxLines: 2,
                        style: type.headlineSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    if (distance.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        distance,
                        style: type.meta.copyWith(color: colors.textSecondary),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                MovimentoIndicator(nivel: place.nivelMovimento),
                const SizedBox(height: AppSpacing.sm),
                _details(context, full: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
