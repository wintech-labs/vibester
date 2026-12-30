import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/common/fit_text.dart';
import 'package:mobile/widgets/graffiti/brush_rule.dart';
import 'package:mobile/widgets/motion/vibester_pressable.dart';

/// Abertura de seção.
///
/// Um título curto em Anybody e, à direita, a ação. Não há mais linha miúda
/// em cima do título: ou ela repetia o que ele já dizia, ou era informação de
/// verdade — e aí vira [subtitle], em frase e no tamanho de ler.
class SectionHeader extends StatelessWidget {
  /// Título em caixa normal ('Tá rolando'). Curto — é manchete, não frase.
  final String title;

  /// Uma linha de apoio abaixo do título, quando o título sozinho não
  /// explica o critério da seção.
  final String? subtitle;

  /// Ação à direita. Sem label: usa 'Ver tudo'.
  final VoidCallback? onActionTap;
  final String actionLabel;

  /// Traço de pincel abaixo do bloco. Reservado para a primeira seção da
  /// tela — se toda seção tiver, nenhuma tem.
  final bool brush;

  /// Respiro em volta. O padrão separa seções numa tela rolável; dentro de um
  /// bloco que já tem margem própria, passe a sua.
  final EdgeInsets padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onActionTap,
    this.actionLabel = 'Ver tudo',
    this.brush = false,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.screen,
      AppSpacing.xxl,
      AppSpacing.screen,
      AppSpacing.md,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: FitText(
                    title,
                    maxLines: 2,
                    // Seção pede uma linha: estreita mais antes de quebrar.
                    comfortWidth: 68,
                    style: type.displayMedium.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (onActionTap != null) ...[
                const SizedBox(width: AppSpacing.sm),
                _SectionAction(label: actionLabel, onTap: onActionTap!),
              ],
            ],
          ),
          if (brush) ...[
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: 112,
              child: BrushRule(color: colors.brasa, thickness: 5, height: 12),
            ),
          ],
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs + 2),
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

class _SectionAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SectionAction({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      child: VibesterPressable(
        onTap: onTap,
        borderRadius: AppRadius.pillAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: AppSpacing.sm),
              Text(
                label,
                style: context.typography.labelLarge.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: colors.accentText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
