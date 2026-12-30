import 'package:flutter/material.dart';
import 'package:mobile/theme/app_motion.dart';
import 'package:mobile/theme/app_spacing.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/navigation/navbar_center_action.dart';
import 'package:mobile/widgets/navigation/navbar_item.dart';
import 'package:mobile/widgets/navigation/navbar_tokens.dart';

export 'package:mobile/widgets/navigation/navbar_item.dart'
    show NavbarDestination;

/// Navegação principal do Vibester: barra presa embaixo, só com ícones.
///
/// ```text
/// ────────────────────────────────────   fio
///   casa    lupa   [ + ]   chama   foto   52 de altura, vagas iguais
///                                         área do sistema
/// ```
///
/// Fundo chapado na cor da tela, sem desfoque nem sombra: a barra fica sobre
/// listas que rolam, e assim rolar não custa nada a mais. O destino atual é o
/// ícone cheio, na cor do texto; o âmbar é só do botão de publicar.
///
/// O componente não decide nada de navegação: recebe [currentIndex] e devolve
/// [onDestinationSelected]. Quem manda é a casca (`HomeScreen`).
class VibesterNavbar extends StatelessWidget {
  final List<NavbarDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  /// Publicar, no meio da fileira. Nulo tira o botão.
  final VoidCallback? onCreate;

  /// Destino que acende o ponto de não lidas.
  final int? badgeIndex;
  final int badgeCount;

  /// Falso desliza a barra para fora da tela (usado no scroll).
  final bool visible;

  /// Posição da tela enquanto o dedo a arrasta entre destinos (0 = primeiro,
  /// 1.5 = no meio do caminho entre o segundo e o terceiro). `null` quando não
  /// há arraste.
  ///
  /// Com valor, o ícone de saída esvazia e o de chegada enche na medida do
  /// dedo, quadro a quadro.
  ///
  /// `ValueNotifier` e não `ValueListenable` só porque é o tipo que já chega
  /// pelo import do material, sem um import de `foundation` a mais.
  final ValueNotifier<double?>? dragPosition;

  const VibesterNavbar({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onDestinationSelected,
    this.onCreate,
    this.badgeIndex,
    this.badgeCount = 0,
    this.visible = true,
    this.dragPosition,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final middle = destinations.length ~/ 2;

    // `viewPadding` e não `padding`: este encolhe com o teclado aberto, e a
    // barra daria um pulo ao fechá-lo.
    final systemInset = MediaQuery.viewPaddingOf(context).bottom;

    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 1),
      duration: context.adaptiveMotion(NavbarTokens.hide),
      curve: AppMotion.standard,
      child: IgnorePointer(
        ignoring: !visible,
        child: ExcludeSemantics(
          excluding: !visible,
          child: RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.background,
                border: Border(
                  top: BorderSide(
                    color: colors.hairline,
                    width: AppStroke.hairline,
                  ),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: NavbarTokens.bottomSpace(systemInset),
                ),
                child: SizedBox(
                  height: NavbarTokens.height,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, destination) in destinations.indexed) ...[
                        if (i == middle && onCreate != null)
                          Expanded(child: NavbarCenterAction(onTap: onCreate!)),
                        Expanded(
                          child: NavbarItem(
                            destination: destination,
                            index: i,
                            active: i == currentIndex,
                            badgeCount: i == badgeIndex ? badgeCount : 0,
                            dragPosition: dragPosition,
                            onTap: () => onDestinationSelected(i),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
