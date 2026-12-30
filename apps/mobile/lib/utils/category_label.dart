import 'package:diacritic/diacritic.dart';

const _labels = {
  'bar': 'Bar',
  'night_club': 'Balada',
  'restaurant': 'Restaurante',
  'cafe': 'Café',
  'music': 'Música',
};

/// Categoria na língua de quem lê.
///
/// A API devolve o valor da fonte: `bar`, `night_club` e `cafe` nos lugares
/// (vocabulário do Google Places), `MUSIC` e `Festa` nos eventos. Em caixa
/// alta isso passava; em caixa normal, `night_club` aparece cru na tela.
String categoryLabel(String raw) {
  final value = raw.trim().replaceAll('_', ' ');
  final known = _labels[raw.trim().toLowerCase()];
  if (known != null || value.isEmpty) return known ?? '';

  final shouting = value == value.toUpperCase();
  return value[0].toUpperCase() +
      (shouting ? value.substring(1).toLowerCase() : value.substring(1));
}

/// Se [query] (chip de filtro ou termo digitado) fala da categoria [raw].
///
/// Compara com o valor da API e com o rótulo, para "Baladas" achar
/// `night_club`, e aceita o plural dos chips ("Bares", "Restaurantes").
bool categoryMatches(String raw, String query) {
  final term = _normalize(query);
  return {raw, categoryLabel(raw)}
      .map(_normalize)
      .any(
        (name) =>
            name.isNotEmpty &&
            (name.contains(term) || term == '${name}s' || term == '${name}es'),
      );
}

String _normalize(String text) => removeDiacritics(text.trim().toLowerCase());
