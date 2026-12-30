import 'package:flutter/material.dart';
import 'package:mobile/providers/feed/publication_list_provider.dart';
import 'package:mobile/providers/safety/block_provider.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/cards/feed/publication_card.dart';
import 'package:mobile/widgets/common/screen_header.dart';
import 'package:mobile/widgets/common/vibester_state.dart';
import 'package:provider/provider.dart';

/// Argumentos da rota `AppRoutes.placePublications`.
class PlacePublicationsArgs {
  final String title;

  /// Ids na ordem em que aparecem aqui: o tocado primeiro.
  final List<String> postIds;

  const PlacePublicationsArgs({required this.title, required this.postIds});
}

/// Posts abertos a partir do feed: um só, pela foto, ou os de um lugar, pela
/// fileira.
///
/// Mostra os mesmos posts do [PublicationListProvider], não uma cópia: curtir,
/// excluir ou bloquear aqui já vale no feed.
class PlacePublicationsScreen extends StatelessWidget {
  final PlacePublicationsArgs args;

  const PlacePublicationsScreen({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    final blocks = context.watch<BlockProvider>();
    final byId = {
      for (final post in context.watch<PublicationListProvider>().publications)
        if (!blocks.isBlocked(post.authorId)) post.id: post,
    };
    final posts = [for (final id in args.postIds) ?byId[id]];

    return Scaffold(
      backgroundColor: context.colors.noturno,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: ScreenHeader(title: args.title)),
            if (posts.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: VibesterState(
                  headline: 'Nada por aqui',
                  message: 'Estes posts não estão mais no feed.',
                  icon: Icons.photo_camera_outlined,
                ),
              )
            else
              SliverList.separated(
                itemCount: posts.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.xxl),
                itemBuilder: (_, index) =>
                    PublicationCard(publication: posts[index]),
              ),
            const SliverPadding(
              padding: EdgeInsets.only(bottom: AppSpacing.huge),
            ),
          ],
        ),
      ),
    );
  }
}
