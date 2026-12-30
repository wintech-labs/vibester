import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/utils/event_time.dart';
import 'package:mobile/utils/price_level.dart';

/// 'A 400 m · nota 4,7 · $$'. O que a API não devolveu não entra.
String placeFacts(PlaceModel place, {double? meters}) {
  final distance = formatDistance(meters);
  final price = priceGlyph(place.nivelPrecoMedio);
  final text = [
    if (distance.isNotEmpty) 'a $distance',
    if (place.avaliacao > 0)
      'nota ${place.avaliacao.toStringAsFixed(1).replaceAll('.', ',')}',
    if (price.isNotEmpty) price,
  ].join(' · ');
  return text.isEmpty ? '' : text[0].toUpperCase() + text.substring(1);
}
