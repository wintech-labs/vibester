import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:mobile/models/user/user_model.dart';
import 'package:mobile/service/api_client.dart';
import 'package:mobile/service/auth_storage_service.dart';

class UserProvider extends ChangeNotifier {
  UserModel? _user;

  UserModel? get user => _user;

  void setUser(UserModel user) {
    final photoChanged = _user != null && _user!.fotoPerfil != user.fotoPerfil;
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
