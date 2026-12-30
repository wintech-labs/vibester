import 'package:flutter/material.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/theme_extensions.dart';

/// Movimento do estabelecimento (`PlaceModel.nivelMovimento`, 0–5).
///
/// É o dado mais vivo do produto — a única coisa no app que responde "está
/// cheio agora?" — então ganha uma leitura própria: cinco barras que enchem
/// da esquerda pra direita, mais a palavra ao lado.
///
/// O rótulo importa por acessibilidade: barras coloridas sozinhas comunicam
/// só para quem distingue a cor e conta os blocos. O texto é o que garante a
/// informação para todo mundo (§56 do briefing).
class MovimentoIndicator extends StatelessWidget {
  final int nivel;

  /// Exibe o rótulo textual ao lado das barras.
  final bool showLabel;

  /// Barras menores, para uso dentro de card compacto.
  final bool compact;

  const MovimentoIndicator({
    super.key,
    required this.nivel,
    this.showLabel = true,
    this.compact = false,
  });

  /// Leitura textual do nível. Derivada do dado, não inventada.
  static String labelFor(int nivel) => switch (nivel) {
    <= 0 => 'Sem medição agora',
    1 => 'Vazio',
    2 => 'Tranquilo',
    3 => 'Movimentado',
    4 => 'Cheio',
    _ => 'Lotado',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Quanto mais cheio, mais quente: baixo fica no âmbar, alto vai pra
    // brasa. Ambas são da paleta — não há cor nova aqui.
    final active = nivel >= 4 ? colors.brasa : colors.ambar;
    final width = compact ? 10.0 : 13.0;
    const height = 5.0;

    // Sem leitura não há barra vazia: cinco traços apagados parecem "vazio",
    // que é uma medida — e aqui não existe medida nenhuma.
    if (nivel <= 0) {
      if (!showLabel) return const SizedBox.shrink();
      return Text(
        labelFor(nivel),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.typography.meta.copyWith(color: colors.textMuted),
      );
    }

    return Semantics(
      label: 'Movimento: ${labelFor(nivel).toLowerCase()}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Sem espaço para os dois, as barras encolhem: a palavra é que
          // garante a leitura.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 5; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 3),
                      child: AnimatedContainer(
                        duration: context.adaptiveMotion(AppMotion.ui),
                        curve: AppMotion.standard,
                        width: width,
                        height: height,
                        decoration: BoxDecoration(
                          color: i < nivel
                              ? active.withValues(alpha: 1 - i * 0.12)
                              : colors.grey.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (showLabel) ...[
            const SizedBox(width: 7),
            Text(
              labelFor(nivel),
              maxLines: 1,
              style: context.typography.labelMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: nivel >= 4 ? colors.liveText : colors.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
