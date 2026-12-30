import 'package:flutter/material.dart';
import 'package:mobile/models/feed/publication_model.dart';
import 'package:mobile/providers/feed/publication_list_provider.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/numbers.dart';
import 'package:mobile/widgets/motion/like_heart.dart';
import 'package:provider/provider.dart';

/// Curtida do post no feed: o coração animado (`LikeHeart`) e o contador
/// animando entre os valores.
class LikeIndicator extends StatelessWidget {
  final PublicationModel publication;
  const LikeIndicator({super.key, required this.publication});

  void _toggleLike(BuildContext context) {
    final userId = context.read<UserProvider>().user?.accountId;
    if (userId == null) return;
    context.read<PublicationListProvider>().toggleLike(publication.id, userId);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: publication.isLiked ? 'Descurtir' : 'Curtir',
      child: GestureDetector(
        onTap: () => _toggleLike(context),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          // Alvo de toque confortável sem caixa visível em volta: a ação é o
          // ícone, não um botão desenhado. Sem respiro à esquerda, para o
          // coração alinhar com a legenda.
          padding: const EdgeInsets.fromLTRB(0, 10, 12, 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              LikeHeart(
                // Com a chave, um card reaproveitado para outro post não
                // "celebra" a troca de dados como se fosse uma curtida.
                key: ValueKey(publication.id),
                liked: publication.isLiked,
                inactiveColor: context.colors.textSecondary,
              ),
              const SizedBox(width: 8),
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: publication.likes),
                duration: context.adaptiveMotion(AppMotion.ui),
                curve: AppMotion.standard,
                builder: (context, value, _) => Text(
                  formatCount(value),
                  style: context.typography.titleSmall.copyWith(
                    color: context.colors.textPrimary,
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
