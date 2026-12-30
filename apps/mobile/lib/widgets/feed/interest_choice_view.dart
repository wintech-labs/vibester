import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/feed_mix.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/feed/feed_shapes.dart';
import 'package:mobile/widgets/feed/place_facts.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// "Sentar ou dançar?" Tocar num lado faz a foto crescer e abre os lugares
/// daquele tipo; tocar de novo fecha.
class InterestChoiceView extends StatefulWidget {
  final InterestChoice choice;
  final LatLng? userPosition;

  const InterestChoiceView({
    super.key,
    required this.choice,
    this.userPosition,
  });

  @override
  State<InterestChoiceView> createState() => _InterestChoiceViewState();
}

class _InterestChoiceViewState extends State<InterestChoiceView>
    with AutomaticKeepAliveClientMixin {
  int? _selected;

  /// Sem isto a escolha se perderia ao rolar para longe e voltar, e a lista
  /// mudaria de altura sozinha.
  @override
  bool get wantKeepAlive => _selected != null;

  void _toggle(int side) {
    setState(() => _selected = _selected == side ? null : side);
    updateKeepAlive();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final options = [widget.choice.first, widget.choice.second];
    final selected = _selected;
    final duration = context.adaptiveMotion(AppMotion.ui);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: feedTextInset),
          child: Text(
            widget.choice.title,
            style: context.typography.titleLarge.copyWith(
              color: context.colors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: feedPhotoInset),
          child: ClipRRect(
            borderRadius: feedPhotoRadius,
            child: SizedBox(
              height: 240,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final total = constraints.maxWidth - AppSpacing.xs;
                  double widthOf(int side) => switch (selected) {
                    null => total / 2,
                    final s when s == side => total * 0.68,
                    _ => total * 0.32,
                  };
                  return Row(
                    children: [
                      for (var side = 0; side < 2; side++) ...[
                        if (side == 1) const SizedBox(width: AppSpacing.xs),
                        AnimatedContainer(
                          duration: duration,
                          curve: AppMotion.standard,
                          width: widthOf(side),
                          child: _Side(
                            option: options[side],
                            // A foto é sempre pedida no maior tamanho: mudar
                            // junto com a largura redecodificaria a cada
                            // quadro.
                            imageWidth: total * 0.68,
                            selected: selected == side,
                            onTap: () => _toggle(side),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: AppMotion.standard,
          alignment: Alignment.topCenter,
          child: selected == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Column(
                    children: [
                      for (final place in options[selected].places)
                        _PlaceRow(
                          place: place,
                          meters: metersBetween(widget.userPosition, place),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _Side extends StatelessWidget {
  final ChoiceOption option;
  final double imageWidth;
  final bool selected;
  final VoidCallback onTap;

  const _Side({
    required this.option,
    required this.imageWidth,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: selected,
      label: option.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: OverflowBox(
                minWidth: imageWidth,
                maxWidth: imageWidth,
                child: VibesterImage(source: option.image),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(gradient: context.colors.photoScrim),
            ),
            Positioned(
              left: AppSpacing.md,
              right: AppSpacing.xs,
              bottom: AppSpacing.md,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  option.label,
                  style: context.typography.titleLarge.copyWith(
                    color: Colors.white,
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

class _PlaceRow extends StatelessWidget {
  final PlaceModel place;
  final double? meters;

  const _PlaceRow({required this.place, this.meters});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    final facts = placeFacts(place, meters: meters);

    return VibesterPressable(
      pressScale: 0.98,
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.placeDetail,
        arguments: place.id,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: feedTextInset,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: feedThumbRadius,
              child: VibesterImage(
                source: place.profileImage,
                width: 48,
                height: 48,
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
                    style: type.titleSmall.copyWith(color: colors.textPrimary),
                  ),
                  if (facts.isNotEmpty)
                    Text(
                      facts,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.meta.copyWith(color: colors.textSecondary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
