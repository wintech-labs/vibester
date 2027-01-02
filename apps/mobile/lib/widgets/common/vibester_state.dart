import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/graffiti/grain.dart';
import 'package:mobile/widgets/graffiti/scribble_mark.dart';

/// Estado vazio ou de erro do Vibester.
///
/// Um estado vazio é uma tela como outra qualquer: precisa dizer **o que
/// aconteceu**, **por quê** e **o que fazer agora**. A personalidade entra na
/// manchete curta (a voz de cartaz do produto), nunca no lugar da informação
/// — "Hoje tá quieto" é a manchete; a linha de baixo continua explicando o
/// motivo em português claro.
class VibesterState extends StatelessWidget {
  /// Manchete curta, 1–4 palavras, em caixa normal.
  final String headline;

  /// O que aconteceu e o que o usuário pode fazer. Uma ou duas linhas.
  final String message;

  /// Ação principal. Em erro, quase sempre 'Tentar de novo'.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Ícone de sistema exibido acima da manchete.
  final IconData icon;

  /// Ilustração (asset) exibida no lugar do bloco com ícone — ex.: o mascote.
  final String? illustration;

  /// Usa `brasa` no ícone e no risco. O botão continua âmbar: quem resolve o
  /// erro é a ação principal da tela.
  final bool isError;

  /// Altura da ilustração. Largura segue a proporção do asset.
  static const double _illustrationHeight = 160;

  const VibesterState({
    super.key,
    required this.headline,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.icon = Icons.explore_off_outlined,
    this.illustration,
    this.isError = false,
  });

  /// Falha de carregamento. Mantém a mensagem tratada vinda do service —
  /// nunca uma `DioException` crua.
  const VibesterState.error({
    super.key,
    this.headline = 'Deu erro',
    required this.message,
    this.actionLabel = 'Tentar de novo',
    this.onAction,
    this.icon = Icons.wifi_off_rounded,
  }) : illustration = null,
       isError = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = isError ? colors.brasa : colors.ambar;

    return Align(
      // À esquerda, na margem da tela: centralizado, um texto curto deslocava
      // o bloco inteiro para o meio.
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screen,
          vertical: AppSpacing.huge,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (illustration != null)
              // Decodifica no tamanho exibido: o asset original é enorme e
              // decodificá-lo inteiro custaria centenas de MB de memória.
              Image.asset(
                illustration!,
                height: _illustrationHeight,
                cacheHeight:
                    (_illustrationHeight *
                            MediaQuery.devicePixelRatioOf(context))
                        .round(),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              )
            else
              // Bloco de "parede": superfície com grão e o ícone dentro. Dá
              // presença ao vazio sem precisar de ilustração.
              ClipRRect(
                borderRadius: AppRadius.smAll,
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: ColoredBox(
                    color: colors.surface,
                    child: Grain(
                      opacity: 0.08,
                      child: Center(child: Icon(icon, size: 26, color: accent)),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.xl),
            Stack(
              clipBehavior: Clip.none,
              children: [
                FitText(
                  headline,
                  fill: true,
                  maxWidth: 108,
                  maxLines: 3,
                  style: context.typography.displayLarge.copyWith(
                    color: colors.textPrimary,
                    fontSize: 40,
                  ),
                ),
                Positioned(
                  left: -6,
                  right: -10,
                  bottom: -9,
                  child: ScribbleMark(
                    shape: ScribbleShape.underline,
                    color: accent.withValues(alpha: 0.85),
                    size: const Size(140, 13),
                    strokeWidth: 2.6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              message,
              style: context.typography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.xl),
              VibesterButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
