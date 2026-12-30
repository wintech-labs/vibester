import 'package:flutter/material.dart';
import 'package:mobile/theme/theme_extensions.dart';
import 'package:mobile/widgets/navigation/navbar_icons.dart';
import 'package:mobile/widgets/navigation/navbar_pressable.dart';
import 'package:mobile/widgets/navigation/navbar_tokens.dart';

/// Ação central da navbar: publicar.
///
/// É a única vaga que não leva a um lugar, e a única com cor: âmbar chapado,
/// como todo botão principal do app.
class NavbarCenterAction extends StatelessWidget {
  final VoidCallback onTap;

  const NavbarCenterAction({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return NavbarPressable(
      onTap: onTap,
      scale: NavbarTokens.publishPressScale,
      label: 'Publicar',
      child: Container(
        width: NavbarTokens.publishSize.width,
        height: NavbarTokens.publishSize.height,
        decoration: BoxDecoration(
          color: colors.ambar,
          borderRadius: BorderRadius.circular(NavbarTokens.publishRadius),
        ),
        child: Icon(
          NavbarIcons.plus,
          size: NavbarTokens.publishIconSize,
          color: colors.onAmbar,
        ),
      ),
    );
  }
}
