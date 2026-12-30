import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:mobile/models/user/user_model.dart';
import 'package:mobile/service/api_client.dart';
import 'package:mobile/service/auth_storage_service.dart';
import 'package:mobile/service/user/user_service.dart';
import 'package:mobile/utils/vibe.dart';

class UserProvider extends ChangeNotifier {
  UserModel? _user;

  UserModel? get user => _user;

  void setUser(UserModel user) {
    final photoChanged = _user != null && _user!.fotoPerfil != user.fotoPerfil;
    // As respostas de edição (nome, bio, foto) não trazem estes dois.
    if (_user?.accountId == user.accountId) {
      user.favoritePlaceIds ??= _user?.favoritePlaceIds;
      user.favoritesHidden ??= _user?.favoritesHidden;
    }
    _user = user;
    // A sessão salva é a do dia do login. Sem isto, quem trocasse a foto e
    // reabrisse o app veria a antiga na navbar até passar pelo perfil. Se a
    // gravação falhar, fica a anterior.
    if (photoChanged) AuthStorageService.saveSession(user).ignore();
    notifyListeners();
  }

  void atualizarCampo(String campo, String valor) {
    if (_user == null) return;

    switch (campo) {
      case 'nome':
        _user!.nome = valor;
        break;
      case 'nomeUsuario':
        _user!.nomeUsuario = valor;
        break;
      case 'bio':
        _user!.bio = valor;
        break;
      case 'interesses':
        _user!.interesses = valor;
        break;
      case 'email':
        _user!.email = valor;
        break;
      case 'telefone':
        _user!.telefone = valor;
        break;
      case 'dataNascimento':
        _user!.dataNascimento = valor;
        break;
      case 'cidade':
        _user!.cidade = valor;
        break;
    }
    notifyListeners();
  }

  Future<void> _publishing = Future.value();

  /// Leva a vibe e os lugares favoritos ao perfil no servidor, para quem visita
  /// vê-los. Só chama a API quando algo mudou. Um envio por vez, na ordem: em
  /// paralelo, o mais velho poderia chegar por último e valer.
  Future<void> publishTaste(Vibe vibe, List<String> placeIds) {
    final accountId = _user?.accountId;
    return _publishing = _publishing.then((_) async {
      final user = _user;
      final placesBefore = user?.favoritePlaceIds;
      // Sem saber o que está gravado, gravar por cima pode apagar.
      if (user == null || user.accountId != accountId || placesBefore == null) {
        return;
      }
      final vibeBefore = user.vibe;
      final vibeId = vibe == Vibe.nenhuma ? vibeBefore : vibe.name;
      if (vibeId == vibeBefore && listEquals(placeIds, placesBefore)) return;

      user
        ..vibe = vibeId
        ..favoritePlaceIds = placeIds;
      try {
        await UserService().updateTaste(
          vibe: vibeId,
          favoritePlaceIds: placeIds,
        );
      } catch (e) {
        // Volta ao que está gravado: a próxima sincronização tenta de novo.
        debugPrint('Não foi possível gravar a vibe e os favoritos: $e');
        user
          ..vibe = vibeBefore
          ..favoritePlaceIds = placesBefore;
      }
    });
  }

  /// Esconde ou mostra os favoritos a quem visita o perfil. A tela muda na hora
  /// e volta atrás se o servidor não gravar; devolve se gravou.
  Future<bool> setFavoritesHidden(bool hidden) {
    final accountId = _user?.accountId;
    void show(bool value) {
      if (_user == null || _user!.accountId != accountId) return;
      _user!.favoritesHidden = value;
      notifyListeners();
    }

    show(hidden);
    final sent = _publishing.then((_) async {
      if (_user == null || _user!.accountId != accountId) return false;
      try {
        await UserService().updateTaste(favoritesHidden: hidden);
        return true;
      } catch (e) {
        debugPrint('Não foi possível mudar quem vê os favoritos: $e');
        show(!hidden);
        return false;
      }
    });
    _publishing = sent;
    return sent;
  }

  /// Ajuste local do contador do perfil depois de publicar ou excluir, sem
  /// refazer a busca do perfil inteiro.
  void ajustarTotalPosts(int delta) {
    if (_user == null) return;
    _user!.totalPosts = max(0, _user!.totalPosts + delta);
    notifyListeners();
  }

  Future<void> logout() async {
    _user = null;
    // Não espera o servidor: a sessão local some na hora, com ou sem rede.
    unawaited(ApiClient.logout());
    await AuthStorageService.clearSession();
    notifyListeners();
  }

  void limpar() {
    _user = null;
    notifyListeners();
  }
}
