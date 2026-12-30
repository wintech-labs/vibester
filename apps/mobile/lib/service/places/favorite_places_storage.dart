import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lugares favoritos de cada conta, guardados no aparelho.
///
/// Local pelo mesmo motivo de `InterestsStorage`: o backend ainda não tem
/// favorito de estabelecimento. A chave leva a conta para uma não herdar os
/// favoritos da outra no mesmo aparelho.
class FavoritePlacesStorage {
  FavoritePlacesStorage._();

  static String _key(String accountId) => 'favorite_places_$accountId';

  static Future<List<PlaceModel>> load(String accountId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return [
        for (final raw in prefs.getStringList(_key(accountId)) ?? const [])
          PlaceModel.fromJson(jsonDecode(raw) as Map<String, dynamic>)
            ..isFavorite = true,
      ];
    } catch (e) {
      debugPrint('Não foi possível ler os favoritos: $e');
      return [];
    }
  }

  static Future<void> save(String accountId, List<PlaceModel> places) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key(accountId), [
        for (final place in places)
          // `toJson` usa os nomes de envio; estes três são os da leitura.
          jsonEncode({
            ...place.toJson(),
            'id': place.id,
            'priceIndicator': place.nivelPrecoMedio,
            'endereco': place.endereco,
          }),
      ]);
    } catch (e) {
      debugPrint('Não foi possível salvar os favoritos: $e');
    }
  }
}
