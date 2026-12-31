import 'package:flutter/widgets.dart';
import 'package:mobile/models/user/interest_model.dart';

/// As impressões do onboarding, geradas por `tool/onboarding_prints.py`:
/// retícula e duas tintas já aplicadas, para nada disso custar no aparelho.
abstract final class OnboardingPrints {
  static const _dir = 'assets/img/onboarding';

  static const groundNight = '$_dir/ground_night.webp';
  static const groundAmber = '$_dir/ground_amber.webp';
  static const groundEmber = '$_dir/ground_ember.webp';
  static const party = '$_dir/hero_party.webp';
  static const friends = '$_dir/hero_friends.webp';

  /// A foto da tela de entrada, de `tool/entrance_print.py`. O degradê até o
  /// noturno já vem nela.
  static const entrance = '$_dir/entrance.webp';

  /// Só a retícula, para a foto de evento que chega da API.
  static const screen = '$_dir/screen.png';

  static String wall(int index) => '$_dir/wall_${index + 1}.webp';

  static String interest(String id, {required bool lit}) =>
      '$_dir/interest_$id${lit ? '' : '_off'}.webp';

  /// Tudo que precisa estar decodificado antes do primeiro rasgo: uma imagem
  /// que chega no meio do gesto aparece como um buraco no cartaz.
  static void precache(BuildContext context) {
    for (final path in [
      groundNight,
      party,
      groundAmber,
      for (var i = 0; i < 6; i++) wall(i),
      for (final i in defaultInterests) ...[
        interest(i.id, lit: true),
        interest(i.id, lit: false),
      ],
      groundEmber,
      friends,
    ]) {
      precacheImage(AssetImage(path), context, onError: (_, _) {});
    }
  }
}

/// As tintas da impressão. São da foto, não da interface: violeta, turquesa,
/// rosa e azul existem só aqui, para dar contraste a tanto laranja, e não são
/// cores do app. As três últimas são das categorias do EXPLORAR.
abstract final class PrintInks {
  static const night = Color(0xFF0C0910);
  static const navy = Color(0xFF17112A);
  static const amber = Color(0xFFF88806);
  static const ember = Color(0xFFFF4D1C);
  static const violet = Color(0xFF6A48E8);
  static const teal = Color(0xFF1FB8A6);
  static const pink = Color(0xFFF0438F);
  static const blue = Color(0xFF3D8BFF);
}
