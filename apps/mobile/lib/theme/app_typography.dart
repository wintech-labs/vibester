import 'package:flutter/material.dart';

/// Tokens de tipografia do Vibester.
///
/// O sistema tem duas vozes:
///
/// * **Anybody** — a assinatura. Larga, pesada e **sempre em caixa-alta**:
///   título de tela e de seção, nome de rolê e de lugar, botão, aba, filtro,
///   adesivo e número. É ela que faz reconhecer uma tela do Vibester com o
///   logotipo coberto.
/// * **Inter** (`ThemeData.fontFamily`, aplicada globalmente em [AppTheme]) —
///   todo o resto: corpo, detalhe, campo, data, distância, contador.
///   Em caixa normal, no tamanho de ler andando na rua.
///
/// Três regras que valem em qualquer tela:
///
/// 1. Nada abaixo de **13px**. Rótulo miúdo, espaçado e em caixa-alta não
///    existe mais: a informação vira frase ("21h30 · Filin").
/// 2. Título que precisa caber numa largura usa `FitText`
///    (`widgets/common/fit_text.dart`), que estreita a letra em vez de quebrar
///    ou cortar o nome. O arquivo da fonte é variável, com o eixo de largura
///    (`wdth`) de 50 a 150.
/// 3. A Anybody só tem os pesos 700–900 no arquivo do app e foi ajustada para
///    caixa-alta: não use em texto corrido nem em minúscula.
///
/// Ao contrário de `AppColors`, esta classe NÃO é um `ThemeExtension`:
/// tamanho/peso não variam entre tema claro/escuro no Vibester — só a cor do
/// texto varia, e isso já é resolvido via `context.colors.*`. Instância
/// `const` única, acessada por `context.typography` (`theme_extensions.dart`).
class AppTypography {
  const AppTypography();

  /// Família dos títulos. Já vem dentro dos tokens; só é citada à parte por
  /// quem monta um estilo próprio.
  static const String displayFamily = 'Anybody';

  /// Família do texto. É o padrão do tema — só precisa ser declarada ao
  /// voltar para ela dentro de um `TextSpan` em Anybody.
  static const String sansFamily = 'Inter';

  static const AppTypography instance = AppTypography();

  // -------------------------------------------------------------------
  // ANYBODY — títulos, nomes, números e ação
  //
  // `height` perto de 1 e `leadingDistribution: even`: a métrica da fonte foi
  // ajustada para a maiúscula ficar no centro da linha, então o texto já nasce
  // centralizado em botão, aba e adesivo, sem empurrão em pixel.
  // -------------------------------------------------------------------

  static const _black = [
    FontVariation('wght', 900),
    FontVariation('wdth', 100),
  ];

  /// Manchete de tela cheia (abertura, apresentação, nome no topo do evento). Uma
  /// por tela, quase sempre dentro de um `FitText` com `fill: true`.
  TextStyle get displayHuge => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 56,
    fontWeight: FontWeight.w900,
    fontVariations: _black,
    letterSpacing: 0,
    height: 0.92,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Título de tela (`ScreenHeader`) e nome em destaque no topo do detalhe.
  /// Sempre num `FitText` com `fill: true`, que ajusta a letra à linha.
  TextStyle get displayLarge => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 54,
    fontWeight: FontWeight.w900,
    fontVariations: _black,
    letterSpacing: 0,
    height: 0.94,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Nome escrito sobre foto grande: rolê no cartaz, categoria no Explorar.
  TextStyle get poster => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 32,
    fontWeight: FontWeight.w900,
    fontVariations: _black,
    letterSpacing: 0,
    height: 0.94,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Título de seção (`SectionHeader`) e de estado vazio.
  TextStyle get displayMedium => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 28,
    fontWeight: FontWeight.w900,
    fontVariations: _black,
    letterSpacing: 0,
    height: 1.0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Título de folha e de diálogo; nome de categoria sobre foto.
  TextStyle get headlineLarge => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 24,
    fontWeight: FontWeight.w900,
    fontVariations: _black,
    letterSpacing: 0,
    height: 1.05,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Título de bloco dentro de uma tela ("LINE-UP", "ONDE É").
  TextStyle get headlineMedium => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 21,
    fontWeight: FontWeight.w900,
    fontVariations: _black,
    letterSpacing: 0,
    height: 1.05,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Nome de lugar, rolê ou pessoa em lista.
  TextStyle get headlineSmall => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 92)],
    letterSpacing: 0,
    height: 1.05,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Rótulo de botão.
  TextStyle get button => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 18,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 100)],
    letterSpacing: 0,
    height: 1.0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Rótulo de aba.
  TextStyle get tab => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 98)],
    letterSpacing: 0,
    height: 1.0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Número que é informação: contador de perfil, nota, dia do mês, código.
  TextStyle get number => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 28,
    fontWeight: FontWeight.w900,
    fontVariations: [FontVariation('wght', 900), FontVariation('wdth', 84)],
    letterSpacing: 0,
    height: 1.0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Texto de adesivo colado sobre foto (`StickerTag`) e rótulo de filtro
  /// (`VibesterChip`).
  TextStyle get sticker => const TextStyle(
    fontFamily: displayFamily,
    fontSize: 14,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation('wght', 800), FontVariation('wdth', 96)],
    letterSpacing: 0,
    height: 1.0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // -------------------------------------------------------------------
  // INTER — rótulos e corpo
  // -------------------------------------------------------------------

  /// Destaque em texto (nome completo numa folha, valor importante).
  TextStyle get titleLarge => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.3,
  );

  /// Frase solta entre os posts do feed, lida como conversa.
  TextStyle get statement => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.45,
  );

  /// Linha principal de lista e de ajuste; valor de ficha.
  TextStyle get titleMedium => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.3,
  );

  /// Nome de quem postou, ação de texto, rótulo de campo.
  TextStyle get titleSmall => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.3,
  );

  /// Texto de abertura de tela e texto digitado em campo.
  TextStyle get bodyLarge => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 17,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.45,
  );

  /// Corpo principal: legenda, descrição, explicação.
  TextStyle get bodyMedium => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.45,
  );

  /// Texto de apoio: ajuda de campo, nota legal, descrição de linha.
  TextStyle get bodySmall => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.4,
  );

  /// "Ver tudo", ação pequena de texto.
  TextStyle get labelLarge => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.2,
  );

  /// Rótulo curto com destaque (nível de lotação, contagem).
  TextStyle get labelMedium => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.2,
  );

  /// Selo e contador — o menor texto do app.
  TextStyle get labelSmall => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.2,
  );

  /// Detalhe de card e de linha: hora, lugar, distância, nota, "há 6 min".
  TextStyle get meta => const TextStyle(
    fontFamily: sansFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.3,
  );
}
