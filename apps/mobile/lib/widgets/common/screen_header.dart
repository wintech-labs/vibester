import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// Cabeçalho de tela secundária.
///
/// Substitui o `AppBar` nas telas internas. Um `AppBar` centraliza um título
/// pequeno numa barra de altura fixa e desperdiça a faixa mais nobre da tela;
/// aqui o título ocupa a largura inteira — a letra alarga ou estreita para
/// isso (ver [FitText]) — e o voltar é um alvo de 44px no canto, alinhado com
/// a margem do conteúdo.
class ScreenHeader extends StatelessWidget {
  /// Título em caixa normal; a maiúscula é da tipografia. Use `\n` para
  /// decidir onde quebrar um título de duas palavras longas.
  final String title;

  /// Uma frase abaixo do título, só quando ela acrescenta algo que o título
  /// não diz. Sem ponto final quando é uma frase só.
  final String? subtitle;

  /// Exibe o botão de voltar. Desligue em tela raiz de destino.
  final bool showBack;

  /// Ação no canto direito (ícone).
  final Widget? action;

  /// Espaço abaixo do bloco.
  final double bottomSpacing;

  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = true,
    this.action,
    this.bottomSpacing = AppSpacing.xl,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        bottomSpacing,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showBack || action != null)
            Row(
              children: [
                if (showBack) const VibesterBackButton(),
                const Spacer(),
                ?action,
              ],
            ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            header: true,
            child: FitText(
              title,
              fill: true,
              maxLines: 2,
              // Título de tela pede uma linha: estreita mais antes de quebrar.
              comfortWidth: 66,
              style: type.displayLarge.copyWith(color: colors.textPrimary),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle!,
              style: type.bodyMedium.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

/// Botão de voltar do cabeçalho. Público para telas que não montam um
/// [ScreenHeader] completo — como o estado de erro de uma tela de detalhe,
/// que sem ele deixaria o usuário preso.
class VibesterBackButton extends StatelessWidget {
  const VibesterBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: 'Voltar',
      child: VibesterPressable(
        onTap: () => Navigator.maybePop(context),
        borderRadius: AppRadius.smAll,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadius.smAll,
            border: Border.all(color: colors.hairline),
          ),
          child: Icon(
            Icons.arrow_back_rounded,
            size: 22,
            color: colors.textPrimary,
          ),
        ),
      ),
    );
  }
}
