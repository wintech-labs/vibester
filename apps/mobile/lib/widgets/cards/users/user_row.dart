import 'package:flutter/material.dart';
import 'package:mobile/routes/app_routes.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/numbers.dart';
import 'package:mobile/utils/username.dart';
import 'package:mobile/widgets/common/vibester_image.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// Uma pessoa numa lista: foto redonda, nome, @ e quantas pessoas a seguem.
///
/// É a mesma linha na busca por pessoas (EXPLORAR) e nas listagens de
/// seguidores/seguindo do perfil — de propósito: quem procurou alguém e quem
/// abriu "quem me segue" está fazendo a mesma coisa, e a lista leva ao mesmo
/// lugar (o perfil da pessoa). Manter as duas num componente só evita que
/// evoluam separadas.
class UserRow extends StatelessWidget {
  final String accountId;
  final String? nome;
  final String? nomeUsuario;
  final String? fotoPerfil;

  /// Quantas pessoas seguem *esta* pessoa. Vem da API; nunca é decorativo.
  final int seguidores;

  const UserRow({
    super.key,
    required this.accountId,
    this.nome,
    this.nomeUsuario,
    this.fotoPerfil,
    this.seguidores = 0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final handle = formatHandle(nomeUsuario);

    return VibesterPressable(
      onTap: accountId.isEmpty
          ? null
          : () => Navigator.pushNamed(
              context,
              AppRoutes.otherProfile,
              arguments: accountId,
            ),
      borderRadius: AppRadius.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            ClipOval(
              child: SizedBox(
                width: 52,
                height: 52,
                child: VibesterImage(
                  source: fotoPerfil ?? '',
                  placeholderIcon: Icons.person_outline_rounded,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nome?.isNotEmpty == true
                        ? nome!
                        : (nomeUsuario?.isNotEmpty == true
                              ? nomeUsuario!
                              : 'Perfil sem nome'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typography.titleMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (handle.isNotEmpty) handle,
                      // Espaço que não quebra: sem lugar na linha, a contagem
                      // desce inteira.
                      seguidores == 1
                          ? '1\u00A0seguidor'
                          : '${formatCount(seguidores)}\u00A0seguidores',
                    ].join('\u00A0· '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.typography.meta.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
