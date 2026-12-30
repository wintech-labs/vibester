import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Medidas e tempos da navegação principal, num lugar só.
class NavbarTokens {
  NavbarTokens._();

  // ---------------------------------------------------------------------
  // Medidas
  // ---------------------------------------------------------------------

  /// Altura da fileira de ícones, sem a área do sistema embaixo.
  static const double height = 52;

  /// Ícone de destino e foto do perfil.
  static const double iconSize = 28;

  /// Botão de publicar. É o tamanho do desenho: o toque vale na vaga inteira.
  static const Size publishSize = Size(50, 36);
  static const double publishRadius = 12;
  static const double publishIconSize = 20;

  /// Ponto de não lidas.
  static const double dotSize = 8;

  /// Folga na cor da barra em volta do ponto e entre a foto e o anel dela.
  static const double gap = 2;

  /// Espaço abaixo da fileira para a área do sistema ([inset]).
  ///
  /// A linha de gestos (até 34) ocupa só o pé dessa área, então os ícones
  /// descem um pouco sobre ela. A barra de três botões do Android (48) é
  /// ocupada por inteiro, e aí a área é respeitada toda.
  static double bottomSpace(double inset) =>
      inset > 40 ? inset : math.max(0, inset - 8);

  // ---------------------------------------------------------------------
  // Movimento
  // ---------------------------------------------------------------------

  /// Quanto o desenho encolhe com o dedo em cima.
  static const double pressScale = 0.88;
  static const double publishPressScale = 0.92;

  /// De onde o ícone preenchido cresce ao virar o atual.
  static const double fillScale = 0.7;

  /// Resposta ao dedo.
  static const Duration press = Duration(milliseconds: 160);

  /// Troca de destino: do traço ao preenchido.
  static const Duration select = Duration(milliseconds: 200);

  /// Esconder e mostrar no scroll. O cabeçalho do feed e o da tela de posts
  /// usam o mesmo tempo, para saírem junto com a barra.
  static const Duration hide = Duration(milliseconds: 260);
}
