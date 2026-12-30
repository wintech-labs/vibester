import 'package:flutter/material.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/feed_mix.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/feed/feed_shapes.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// Recomendação em forma de conversa, logo depois do post que deu vontade de
/// sair: "Você curte games. A 600 m dali fica: Hands Bar."
class NearbyTipLine extends StatelessWidget {
  final NearbyTip tip;

  const NearbyTipLine({super.key, required this.tip});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    final place = tip.place;
    final reason = 'Você curte ${tip.interest.label.toLowerCase()}.';
    final distance = formatDistance(tip.meters);
    // Menos de 5 m arredonda para zero: é na mesma porta.
    final where = tip.meters < 5 ? 'Ali do lado' : 'A $distance dali';
    final quiet = TextStyle(color: colors.textSecondary);

    return Semantics(
      button: true,
      label: '$reason $where fica ${place.nome}. Conhecer',
      excludeSemantics: true,
      child: VibesterPressable(
        pressScale: 0.98,
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.placeDetail,
          arguments: place.id,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            feedTextInset,
            AppSpacing.xs,
            feedTextInset,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$reason $where fica ', style: quiet),
                    if (place.profileImage.isNotEmpty)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: ClipRRect(
                            borderRadius: feedThumbRadius,
                            child: VibesterImage(
                              source: place.profileImage,
                              width: 44,
                              height: 28,
                              placeholderIcon: Icons.storefront_outlined,
                            ),
                          ),
                        ),
                      ),
                    TextSpan(text: '${place.nome}.'),
                  ],
                ),
                style: type.statement.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Conhecer',
                style: type.labelLarge.copyWith(color: colors.accentText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
