import 'package:dio/dio.dart';
import 'package:mobile/models/place/place_model.dart';
import 'package:mobile/service/api_client.dart';
import 'package:mobile/service/api_endpoints.dart';
import 'package:mobile/service/api_error.dart';

class PlaceService {
  /// [limit] é o tamanho da página (a API aceita até 100 e usa 20 sem ele).
  Future<List<PlaceModel>> getPlaces({int? limit}) async {
    try {
      final response = await ApiClient.dio.get(
        ApiEndpoints.establishments(),
        queryParameters: {'limit': ?limit},
      );
      return _parsePage(response.data);
    } on DioException catch (e) {
      throw Exception(
        apiErrorMessage(e, 'Os lugares não carregaram. Tenta de novo.'),
      );
    }
  }

  Future<List<PlaceModel>> getPlacesByCategory(String category) async {
    try {
      final response = await ApiClient.dio.get(
        ApiEndpoints.establishmentsByCategory(category),
      );
      return _parsePage(response.data);
    } on DioException catch (e) {
      throw Exception(
        apiErrorMessage(e, 'Os lugares não carregaram. Tenta de novo.'),
      );
    }
  }

  Future<PlaceModel> getPlaceById(String id) async {
    try {
      final response = await ApiClient.dio.get(
        ApiEndpoints.establishmentDetail(id),
      );
      return PlaceModel.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(
        apiErrorMessage(e, 'Esse lugar não carregou. Tenta de novo.'),
      );
    }
  }

  // GET /establishments é paginado: com ou sem filtro de categoria a resposta
  // é `{ data: [...], pagination: {...} }`, nunca uma lista crua.
  List<PlaceModel> _parsePage(dynamic body) {
    final List data = body['data'];
    return data.map((json) => PlaceModel.fromJson(json)).toList();
  }
}
