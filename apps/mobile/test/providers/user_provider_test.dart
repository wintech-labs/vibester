import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/user/user_model.dart';
import 'package:mobile/providers/user/user_provider.dart';
import 'package:mobile/service/auth_storage_service.dart';

/// A foto do perfil aparece na navbar assim que o app abre, e vem da sessão
/// salva no aparelho.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  UserModel perfil({String foto = '', String nome = 'Ana'}) => UserModel(
    accountId: 'conta-1',
    nome: nome,
    nomeUsuario: 'ana',
    fotoPerfil: foto,
    email: '',
    dataNascimento: '',
  );

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await AuthStorageService.saveTokens(accessToken: 'token');
  });

  Future<String?> fotoSalva() async {
    await pumpEventQueue();
    return (await AuthStorageService.loadSession())?.fotoPerfil;
  }

  test('trocar a foto atualiza a sessão salva', () async {
    await AuthStorageService.saveSession(perfil(foto: 'antiga'));
    final provider = UserProvider()..setUser(perfil(foto: 'antiga'));

    provider.setUser(perfil(foto: 'nova'));

    expect(await fotoSalva(), 'nova');
  });

  test('perfil recarregado com a mesma foto não regrava', () async {
    final provider = UserProvider()..setUser(perfil(foto: 'igual'));

    provider.setUser(perfil(foto: 'igual', nome: 'Ana Vibes'));

    expect(await fotoSalva(), isNull);
  });
}
