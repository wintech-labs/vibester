import 'package:flutter/material.dart';
import 'package:mobile/models/feed/publication_model.dart';
import 'package:mobile/models/media/post_media.dart';
import 'package:mobile/models/safety/report_reason.dart';
import 'package:mobile/providers/feed/publication_list_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/relative_time.dart';
import 'package:mobile/utils/username.dart';
import 'package:mobile/widgets/cards/feed/delete_post_action.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/feed/feed_shapes.dart';
import 'package:mobile/widgets/indicators/like_indicator.dart';
import 'package:mobile/widgets/media/post_media_carousel.dart';
import 'package:mobile/widgets/motion/double_tap_like.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';
import 'package:mobile/widgets/safety/report_sheet.dart';
import 'package:mobile/widgets/safety/safety_actions.dart';
import 'package:provider/provider.dart';

/// Publicação no feed.
///
/// A foto e a pessoa conduzem: quem postou e de onde, a foto quase até a
/// borda, a curtida e a legenda. Nada em volta disputa atenção com a imagem.
///
/// O lugar é texto embaixo do @, e leva à página do estabelecimento quando o
/// post traz o id ([PublicationModel.establishmentId]). Post antigo, ou
/// recém-publicado sem o id na resposta, mostra o nome sem toque.
class PublicationCard extends StatelessWidget {
  final PublicationModel publication;

  /// Proporção da foto. O feed varia entre os posts para o ritmo não ficar
  /// igual.
  final double aspectRatio;

  /// Metros do usuário até o lugar, quando há localização.
  final double? placeMeters;

  /// Disparado junto com a navegação para o perfil do autor.
  ///
  /// O card não fala com a telemetria: quem sabe a posição do item na lista e
  /// a superfície em que ele apareceu é quem o montou.
  final VoidCallback? onAuthorTap;

  /// Toque na foto: abre o post com ela inteira.
  final VoidCallback? onPhotoTap;

  const PublicationCard({
    super.key,
    required this.publication,
    this.aspectRatio = 4 / 5,
    this.placeMeters,
    this.onAuthorTap,
    this.onPhotoTap,
  });

  /// Toque duplo na foto só curte — se já está curtido, o coração grande
  /// aparece mas nada vai para a API.
  void _likeFromPhoto(BuildContext context) {
    if (publication.isLiked) return;
    final userId = context.read<UserProvider>().user?.accountId;
    if (userId == null) return;
    context.read<PublicationListProvider>().toggleLike(publication.id, userId);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: feedTextInset),
          child: _AuthorLine(
            publication: publication,
            placeMeters: placeMeters,
            onAuthorTap: onAuthorTap,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: feedPhotoInset),
          child: ClipRRect(
            borderRadius: feedPhotoRadius,
            child: AspectRatio(
              aspectRatio: aspectRatio,
              child: DoubleTapLike(
                onLike: () => _likeFromPhoto(context),
                onTap: onPhotoTap,
                // Foto, vídeo ou carrossel — na ordem de `media`. As
                // bolinhas ficam na base e o contador no topo.
                child: PostMediaCarousel(
                  media: publication.media.isNotEmpty
                      ? publication.media
                      : [
                          if (publication.publicationImage.isNotEmpty)
                            PostMedia.image(publication.publicationImage),
                        ],
                  counterOnTop: true,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: feedTextInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LikeIndicator(publication: publication),
                  const Spacer(),
                  Text(
                    formatRelativeTime(publication.publicatedAt),
                    style: type.meta.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
              if (publication.description.isNotEmpty)
                Text(
                  publication.description,
                  style: type.bodyMedium.copyWith(color: colors.textPrimary),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// O lugar marcado, embaixo do @: "Hands Bar · 600 m".
///
/// O nome corta com reticências e a distância fica inteira: nome de
/// estabelecimento pode ser comprido.
class _PlaceLine extends StatelessWidget {
  final String place;
  final double? meters;

  /// Nulo quando o post não traz o id: a linha aparece igual, só sem toque.
  final VoidCallback? onTap;

  const _PlaceLine({required this.place, this.meters, this.onTap});

  @override
  Widget build(BuildContext context) {
    final style = context.typography.meta.copyWith(
      color: context.colors.textSecondary,
    );
    final distance = formatDistance(meters);

    final line = Padding(
      // Dentro da linha, e não em volta: vira área de toque.
      padding: const EdgeInsets.only(top: AppSpacing.xxs, bottom: AppSpacing.sm),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              place,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          if (distance.isNotEmpty) Text(' · $distance', style: style),
        ],
      ),
    );

    if (onTap == null) {
      return Semantics(
        label: 'Local: $place',
        excludeSemantics: true,
        child: line,
      );
    }
    return Semantics(
      button: true,
      label: 'Abrir $place',
      excludeSemantics: true,
      child: VibesterPressable(
        borderRadius: AppRadius.smAll,
        onTap: onTap,
        child: line,
      ),
    );
  }
}

enum _PostOption { delete, report, block }

/// Linha de autoria: avatar, @, lugar e o menu de opções — excluir no post do próprio
/// usuário; denunciar e bloquear no post de outra pessoa.
class _AuthorLine extends StatelessWidget {
  final PublicationModel publication;
  final double? placeMeters;
  final VoidCallback? onAuthorTap;

  const _AuthorLine({
    required this.publication,
    this.placeMeters,
    this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    final viewerId = context.select<UserProvider, String?>(
      (p) => p.user?.accountId,
    );
    final isOwn =
        viewerId != null &&
        publication.id != null &&
        publication.authorId == viewerId;
    // Denunciar/bloquear precisa de sessão e de saber de quem é o post.
    final canModerate =
        viewerId != null &&
        publication.id != null &&
        publication.authorId != null;

    final openProfile = publication.authorId == null
        ? null
        : () {
            onAuthorTap?.call();
            Navigator.pushNamed(
              context,
              AppRoutes.otherProfile,
              arguments: publication.authorId,
            );
          };
    final place = publication.location ?? '';
    final handle = Text(
      publication.autor.isEmpty ? 'Alguém' : formatHandle(publication.autor),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: type.titleSmall.copyWith(color: colors.textPrimary),
    );

    return Row(
      children: [
        // O nome ao lado já é o botão do perfil; para o leitor de tela, a foto
        // seria o mesmo botão repetido e sem nome.
        ExcludeSemantics(
          child: VibesterPressable(
            borderRadius: AppRadius.pillAll,
            onTap: openProfile,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: ClipOval(
                child: VibesterImage(
                  source: publication.autorProfileImage,
                  width: 36,
                  height: 36,
                  placeholderIcon: Icons.person_outline_rounded,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        // `Expanded` empurra o ⋯ para a borda, seja qual for o tamanho do @.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VibesterPressable(
                borderRadius: AppRadius.smAll,
                onTap: openProfile,
                child: Padding(
                  padding: EdgeInsets.only(
                    top: AppSpacing.sm,
                    bottom: place.isEmpty ? AppSpacing.sm : 0,
                  ),
                  child: handle,
                ),
              ),
              if (place.isNotEmpty)
                _PlaceLine(
                  place: place,
                  meters: placeMeters,
                  onTap: publication.establishmentId == null
                      ? null
                      : () => Navigator.pushNamed(
                          context,
                          AppRoutes.placeDetail,
                          arguments: publication.establishmentId,
                        ),
                ),
            ],
          ),
        ),
        if (canModerate)
          PopupMenuButton<_PostOption>(
            tooltip: 'Opções da publicação',
            color: colors.surfaceRaised,
            borderRadius: AppRadius.pillAll,
            onSelected: (option) => switch (option) {
              _PostOption.delete => confirmAndDeletePost(
                context,
                postId: publication.id!,
              ),
              _PostOption.report => showReportSheet(
                context,
                targetType: ReportTargetType.post,
                targetId: publication.id!,
                targetOwnerId: publication.authorId,
              ),
              _PostOption.block => confirmAndBlockUser(
                context,
                accountId: publication.authorId!,
                displayName: formatHandle(publication.autor),
              ),
            },
            itemBuilder: (_) => [
              if (isOwn)
                _menuItem(
                  context,
                  _PostOption.delete,
                  Icons.delete_outline_rounded,
                  'Excluir publicação',
                )
              else ...[
                _menuItem(
                  context,
                  _PostOption.report,
                  Icons.flag_outlined,
                  'Denunciar publicação',
                ),
                _menuItem(
                  context,
                  _PostOption.block,
                  Icons.block_rounded,
                  'Bloquear perfil',
                ),
              ],
            ],
            // `child` em vez de `icon`: o alvo de 44px fica inteiro dentro do
            // card e os pontos encostam na margem da foto.
            child: SizedBox(
              width: 44,
              height: 44,
              child: Align(
                alignment: Alignment.centerRight,
                child: Icon(Icons.more_horiz_rounded, color: colors.textMuted),
              ),
            ),
          ),
      ],
    );
  }

  PopupMenuItem<_PostOption> _menuItem(
    BuildContext context,
    _PostOption value,
    IconData icon,
    String label,
  ) {
    // A cor de erro fica só para o que apaga de vez.
    final color = value == _PostOption.delete
        ? context.colors.error
        : context.colors.textPrimary;
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              label,
              style: context.typography.titleMedium.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}