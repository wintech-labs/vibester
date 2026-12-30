import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/utils/numbers.dart';
import 'package:mobile/widgets/common/fit_text.dart';

/// Uma aba: rótulo em caixa normal e, se houver, a contagem real.
class VibesterTab {
  final String label;
  final int? count;

  const VibesterTab(this.label, {this.count});
}

/// Abas de largura igual, com a linha âmbar na ativa.
///
/// É o mesmo controle no resultado da busca, nos salvos, nas conexões e no
/// lugar. A contagem fica visível em todas ao mesmo tempo — quem usa decide
/// para onde ir sabendo o que há em cada lado. Rótulo comprido estreita a
/// letra em vez de quebrar a linha ou empurrar as outras abas.
class VibesterTabs extends StatelessWidget {
  final List<VibesterTab> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  /// Margem em volta. O padrão alinha com o conteúdo da tela; passe
  /// `EdgeInsets.zero` para a linha ir de borda a borda.
  final EdgeInsets padding;

  const VibesterTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
    this.padding = AppSpacing.screenH,
  });

  static const double height = 50;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final type = context.typography;

    // A régua divide a largura por igual, então a fonte aumentada tem teto
    // aqui: acima dele a contagem empurraria o rótulo para fora da aba.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.35,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            for (final (i, tab) in tabs.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == selected,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (i == selected) return;
                      HapticFeedback.selectionClick();
                      onSelected(i);
                    },
                    child: AnimatedContainer(
                      duration: context.adaptiveMotion(AppMotion.micro),
                      curve: AppMotion.standard,
                      height: height,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: i == selected
                                ? colors.ambar
                                : colors.hairline,
                            width: AppStroke.marker,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: FitText(
                              tab.label,
                              style: type.tab.copyWith(
                                color: i == selected
                                    ? colors.textPrimary
                                    : colors.textSecondary,
                              ),
                            ),
                          ),
                          if (tab.count != null) ...[
                            const SizedBox(width: AppSpacing.xs + 2),
                            Text(
                              formatCount(tab.count!),
                              style: type.meta.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
