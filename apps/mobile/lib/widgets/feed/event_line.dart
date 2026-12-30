import 'package:flutter/material.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/feed/feed_shapes.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// Um rolê das próximas horas, numa linha entre os posts.
class EventLine extends StatelessWidget {
  final EventModel event;

  const EventLine({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    final when = event.countdownLabel ?? 'Rolando agora';
    final going = event.totalConfirmed;
    final detail = type.meta.copyWith(color: colors.textSecondary);

    return VibesterPressable(
      pressScale: 0.98,
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.eventDetail,
        arguments: event,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: feedTextInset,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: feedThumbRadius,
              child: VibesterImage(
                source: event.imageUrl,
                width: 72,
                height: 72,
                alignment: Alignment.topCenter,
                placeholderIcon: Icons.confirmation_number_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.titleSmall.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    event.localizacao.isEmpty
                        ? when
                        : '$when · ${event.placeLabel}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: detail,
                  ),
                  if (going > 0)
                    Text(
                      going == 1
                          ? '1 pessoa confirmada'
                          : '$going pessoas confirmadas',
                      style: detail,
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
