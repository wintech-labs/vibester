import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/utils/price_level.dart';

void main() {
  test('aceita o símbolo da API e o vocabulário antigo', () {
    expect(priceGlyph(r'$$'), r'$$');
    expect(priceCaption(r'$$'), 'preço médio');
    expect(priceGlyph('alto'), r'$$$');
    expect(priceCaption('alto'), 'preço alto');
    expect(priceCaption('baixo'), 'preço baixo');
  });

  test('valor desconhecido não aparece', () {
    for (final raw in ['', '2', 'PRICE_LEVEL_MODERATE']) {
      expect(priceGlyph(raw), isEmpty, reason: raw);
      expect(priceCaption(raw), isEmpty, reason: raw);
    }
  });
}
