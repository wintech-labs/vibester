import 'package:flutter/material.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/common/fit_text.dart';

/// Pill de filtro/categoria — o controle de descoberta do Vibester.
///
/// Substitui formulário de filtro: o usuário escolhe direto na régua
/// horizontal, sem abrir tela nenhuma. Selecionado, o chip vira sólido em
/// `ambar`; só a cor muda. O rótulo tem sempre o mesmo peso, então a largura
/// fica igual e os chips vizinhos não andam sob o dedo.
///
/// Área de toque garantida em 44px de altura, com o pill quase do mesmo
/// tamanho: nada de alvo minúsculo por elegância.
class VibesterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// Emoji ou ícone à esquerda. Emoji vem dos interesses reais do produto
  /// (`interest_model.dart`), então é `String`, não `IconData`.
  final String? emoji;
  final IconData? icon;

  /// Contador opcional à direita (ex. quantidade de resultados). Só passe
  /// quando o número for real.
  final int? count;

  const VibesterChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.emoji,
    this.icon,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = selected ? colors.onAmbar : colors.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      // Sem isto o leitor de tela falaria o emoji e repetiria o nome.
      label: count == null ? label : '$label, $count',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 44,
          // `widthFactor`: sem ele o Center ocupa a linha inteira dentro de um
          // `Wrap`, e cada chip vai parar sozinho numa linha.
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: context.adaptiveMotion(AppMotion.micro),
              curve: AppMotion.standard,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm + 2,
              ),
              decoration: BoxDecoration(
                color: selected ? colors.ambar : Colors.transparent,
                borderRadius: AppRadius.pillAll,
                border: Border.all(
                  color: selected ? colors.ambar : colors.outline,
                  width: AppStroke.hairline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (emoji != null) ...[
                    Text(
                      emoji!,
                      style: const TextStyle(fontSize: 16, height: 1.15),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                  ] else if (icon != null) ...[
                    Icon(icon, size: 17, color: foreground),
                    const SizedBox(width: AppSpacing.xs + 2),
                  ],
                  // `Flexible`: num `Wrap`, com a fonte do sistema grande, o
                  // rótulo estreita a letra em vez de estourar a linha. Na
                  // régua a largura é livre e ele fica no tamanho natural.
                  Flexible(
                    child: FitText(
                      label,
                      style: context.typography.sticker.copyWith(
                        color: foreground,
                      ),
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '$count',
                      style: context.typography.labelMedium.copyWith(
                        color: selected ? foreground : colors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Régua horizontal de chips com respiro nas bordas da tela.
///
/// Encapsula o padrão repetido de `SingleChildScrollView(horizontal)` +
/// padding — inclusive o detalhe fácil de esquecer: o padding tem que ser do
/// *conteúdo*, não do widget, senão o primeiro chip nasce colado na borda
/// quando a lista está rolada.
class VibesterChipRail extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets padding;

  const VibesterChipRail({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        physics: const BouncingScrollPhysics(),
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }
}
