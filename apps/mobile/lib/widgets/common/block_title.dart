import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/common/fit_text.dart';

/// Título de bloco **dentro** de uma tela: "Line-up", "Onde é", "Tipo de
/// rolê", "Seus registros".
///
/// Fica um degrau abaixo do `SectionHeader`, que abre seção de tela rolável e
/// pode levar ação à direita. Não tem margem própria: quem monta o bloco
/// decide o respiro.
class BlockTitle extends StatelessWidget {
  /// Em caixa normal; a maiúscula é da tipografia.
  final String label;

  /// Contagem à direita do título, em texto comum. Só número real.
  final String? count;

  /// Rótulo de grupo numa lista longa (Ajustes, Novidades): menor e apagado,
  /// para a linha de conteúdo continuar sendo o que se lê primeiro.
  final bool muted;

  const BlockTitle(this.label, {super.key, this.count, this.muted = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    final title = Semantics(
      header: true,
      child: FitText(
        label,
        style: muted
            ? type.tab.copyWith(color: colors.textSecondary)
            : type.headlineMedium.copyWith(color: colors.textPrimary),
      ),
    );

    if (count == null) return title;

    return Row(
      children: [
        Expanded(child: title),
        const SizedBox(width: AppSpacing.sm),
        Text(count!, style: type.meta.copyWith(color: colors.textSecondary)),
      ],
    );
  }
}
