/// Faixa de preço de um lugar, na forma que aparece na tela.
///
/// `priceIndicator` vem da API já como '$'…'$$$'; o cadastro antigo usava
/// 'baixo'/'medio'/'alto'. Fora disso devolve vazio: melhor não mostrar preço
/// do que mostrar um valor que ninguém entende.
String priceGlyph(String level) => switch (level.trim().toLowerCase()) {
  'baixo' => r'$',
  'medio' || 'médio' => r'$$',
  'alto' => r'$$$',
  final value => RegExp(r'^\$+$').hasMatch(value) ? value : '',
};

/// Legenda do símbolo: "preço baixo", "preço médio", "preço alto".
String priceCaption(String level) => switch (priceGlyph(level).length) {
  0 => '',
  1 => 'preço baixo',
  2 => 'preço médio',
  _ => 'preço alto',
};
