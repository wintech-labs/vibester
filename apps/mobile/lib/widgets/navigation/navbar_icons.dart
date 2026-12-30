import 'package:flutter/widgets.dart';

/// Ícones da navbar: Phosphor, em traço (`bold`) no destino em repouso e
/// preenchidos (`fill`) no atual.
///
/// Vêm de uma fonte só do app, com os oito desenhos que a barra usa. Para
/// acrescentar um, veja `tool/navbar_icons.py`.
class NavbarIcons {
  NavbarIcons._();

  static const _family = 'NavbarIcons';

  static const home = IconData(0xe000, fontFamily: _family);
  static const homeFill = IconData(0xe001, fontFamily: _family);

  /// Sem versão preenchida: a lupa cheia vira um pirulito.
  static const search = IconData(0xe002, fontFamily: _family);

  static const flame = IconData(0xe003, fontFamily: _family);
  static const flameFill = IconData(0xe004, fontFamily: _family);
  static const user = IconData(0xe005, fontFamily: _family);
  static const userFill = IconData(0xe006, fontFamily: _family);
  static const plus = IconData(0xe007, fontFamily: _family);
}
