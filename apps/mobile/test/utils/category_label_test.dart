import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/utils/category_label.dart';

void main() {
  test('traduz o que a API devolve', () {
    expect(categoryLabel('bar'), 'Bar');
    expect(categoryLabel('night_club'), 'Balada');
    expect(categoryLabel('cafe'), 'Café');
    expect(categoryLabel('MUSIC'), 'Música');
  });

  test(
    'valor desconhecido vira texto legível, sem mexer no que já está bom',
    () {
      expect(categoryLabel('live_show'), 'Live show');
      expect(categoryLabel('ROOFTOP'), 'Rooftop');
      expect(categoryLabel('Festa'), 'Festa');
      expect(categoryLabel(''), '');
    },
  );

  test('os chips acham a categoria da API, inclusive no plural', () {
    expect(categoryMatches('night_club', 'Baladas'), isTrue);
    expect(categoryMatches('bar', 'Bares'), isTrue);
    expect(categoryMatches('restaurant', 'Restaurantes'), isTrue);
    expect(categoryMatches('cafe', 'café'), isTrue);
    expect(categoryMatches('bar', 'Baladas'), isFalse);
  });

  test('termo que só começa igual não traz a categoria', () {
    expect(categoryMatches('bar', 'barbearia'), isFalse);
    expect(categoryMatches('', 'bar'), isFalse);
  });
}
