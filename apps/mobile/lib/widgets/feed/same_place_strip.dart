import 'package:flutter/material.dart';
import 'package:mobile/models/feed/publication_model.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/username.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/feed/feed_shapes.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// Os outros posts do mesmo lugar, numa fileira embaixo do primeiro.
class SamePlaceStrip extends StatelessWidget {
  final PublicationModel lead;
  final List<PublicationModel> others;
  final ValueChanged<int> onOpen;

  /// Envolve cada foto da fileira. É por onde o feed mede quem viu o quê.
  final Widget Function(int index, Widget tile)? tileBuilder;

  const SamePlaceStrip({
    super.key,
    required this.lead,
    required this.others,
    required this.onOpen,
    this.tileBuilder,
  });

  static const double _photoHeight = 196;

  /// Conta pessoas, não posts: três fotos da mesma pessoa não são "três
  /// pessoas por lá".
  String get _title {
    final people = {
      for (final post in others)
        if (post.authorId != lead.authorId) post.authorId,
    }.length;
    return switch (people) {
      0 => 'Mais fotos de lá',
      1 => 'Mais 1 pessoa por lá',
      _ => 'Mais $people pessoas por lá',
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;
    // Com três ou mais, duas fotos e um pedaço da outra: o corte diz que dá
    // para arrastar. Com menos, elas dividem a largura.
    final screen = MediaQuery.sizeOf(context).width;
    final count = others.length;
    final width = count > 2
        ? (screen * 0.4).clamp(120.0, 190.0)
        : (screen - 2 * feedPhotoInset - (count - 1) * AppSpacing.xs) / count;
    final label = MediaQuery.textScalerOf(context).scale(20) + AppSpacing.md;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            feedTextInset,
            AppSpacing.lg,
            feedTextInset,
            AppSpacing.sm,
          ),
          child: Text(
            _title,
            style: type.labelLarge.copyWith(color: colors.textPrimary),
          ),
        ),
        SizedBox(
          height: _photoHeight + label,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: feedPhotoInset),
            itemCount: others.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
            itemBuilder: (context, index) {
              final post = others[index];
              final author = post.autor.isEmpty
                  ? 'Alguém'
                  : formatHandle(post.autor);
              final tile = Semantics(
                button: true,
                label: 'Ver post de $author',
                excludeSemantics: true,
                child: VibesterPressable(
                  borderRadius: feedPhotoRadius,
                  onTap: () => onOpen(index),
                  child: SizedBox(
                    width: width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: feedPhotoRadius,
                          child: VibesterImage(
                            source: post.publicationImage,
                            width: width,
                            height: _photoHeight,
                            placeholderIcon: Icons.photo_camera_outlined,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.sm,
                            AppSpacing.sm,
                            0,
                            0,
                          ),
                          child: Text(
                            author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type.meta.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
              return tileBuilder?.call(index, tile) ?? tile;
            },
          ),
        ),
      ],
    );
  }
}
