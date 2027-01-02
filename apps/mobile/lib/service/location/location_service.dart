import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Com a permissão negada de vez, ou o GPS desligado, o sistema não pergunta
  /// de novo: só os ajustes do aparelho resolvem. Devolve se os abriu.
  Future<bool> openSettingsIfBlocked() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return Geolocator.openLocationSettings();
    }
    if (await Geolocator.checkPermission() ==
        LocationPermission.deniedForever) {
      return Geolocator.openAppSettings();
    }
    return false;
  }

  /// Se dá para ler a posição sem abrir o pedido de permissão do sistema.
  Future<bool> isAllowed() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  Future<Position> getCurrentPosition() async {
    final servicoAtivado = await Geolocator.isLocationServiceEnabled();
    if (!servicoAtivado) {
      throw Exception(
        'A localização tá desligada. Liga nas configurações do aparelho.',
      );
    }

    var permissao = await Geolocator.checkPermission();

    if (permissao == LocationPermission.denied) {
      permissao = await Geolocator.requestPermission();
      if (permissao == LocationPermission.denied) {
        throw Exception(
          'Sem acesso à localização. Libera pra ver o que tá perto.',
        );
      }
    }

    if (permissao == LocationPermission.deniedForever) {
      throw Exception(
        'O acesso à localização tá bloqueado. '
        'Libera nas configurações do aparelho.',
      );
    }

    // Sem timeLimit, getCurrentPosition pode nunca completar (ambiente
    // fechado, emulador sem posição simulada) e a seção "perto de você"
    // ficava no skeleton para sempre. Precisão média basta para raio em km e
    // resolve bem mais rápido que a alta.
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      final ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null) return ultima;
      rethrow;
    }
  }
}
