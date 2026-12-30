import 'package:flutter/material.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/theme/vibester_dialog.dart';
import 'package:mobile/widgets/buttons/vibester_button.dart';
import 'package:mobile/widgets/common/fit_text.dart';

/// Pergunta antes de uma ação que custa caro desfazer (sair, bloquear,
/// excluir). Devolve `true` só quando a pessoa confirma.
///
/// Os dois botões ocupam a largura toda, um embaixo do outro: em pares de
/// texto no canto, "Cancelar" e "Excluir" ficavam a um dedo de distância.
///
/// [destructive] tira o âmbar do botão de confirmar. Âmbar é a cor da ação
/// que o app quer que aconteça, e excluir não é uma delas.
Future<bool> showVibesterConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  bool destructive = false,
}) async {
  final confirmed = await showVibesterDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final colors = dialogContext.colors;
      final type = dialogContext.typography;

      return Dialog(
        backgroundColor: colors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxl,
          vertical: AppSpacing.xl,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: colors.hairline),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: FitText(
                  title,
                  maxLines: 3,
                  style: type.displayMedium.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                message,
                style: type.bodyMedium.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),
              VibesterButton(
                label: confirmLabel,
                variant: destructive
                    ? VibesterButtonVariant.inverse
                    : VibesterButtonVariant.primary,
                onPressed: () => Navigator.pop(dialogContext, true),
              ),
              const SizedBox(height: AppSpacing.sm),
              VibesterButton(
                label: cancelLabel,
                variant: VibesterButtonVariant.outline,
                onPressed: () => Navigator.pop(dialogContext, false),
              ),
            ],
          ),
        ),
      );
    },
  );

  return confirmed ?? false;
}
