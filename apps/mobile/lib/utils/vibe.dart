import 'package:diacritic/diacritic.dart';
import 'package:flutter/painting.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/models/place/place_model.dart';

const _atividades = 'assets/img/icon-mascote_atividades';
const _expressoes = 'assets/img/icon-mascote';

/// A vibe de uma pessoa: o tipo de rolê que mais aparece nos lugares que ela
/// favoritou ou, sem nenhum, nos eventos em que confirmou presença.
///
/// Os nomes são apelidos, do jeito que a galera fala. Cabem depois de "Sua
/// vibe é", que é como a caixa do onboarding os anuncia.
enum Vibe {
  balada(
    'Baladeiro',
    'Só vai embora quando a luz acende.',
    Color(0xFF33216F),
    Color(0xFF5A3FC4),
    '$_atividades/19_curtindo_festa.png',
  ),
  eletronico(
    'Raveiro',
    'Chega pelo set, fica pelo grave.',
    Color(0xFF13315E),
    Color(0xFF2E62AE),
    '$_atividades/21_sendo_dj.png',
  ),
  rock(
    'Do rock',
    'Se tem banda ao vivo, já chegou.',
    Color(0xFF2A2833),
    Color(0xFF56516C),
    '$_atividades/18_tocando_guitarra.png',
  ),
  sertanejo(
    'Sofrência pura',
    'Canta a letra toda, do modão ao universitário.',
    Color(0xFF5E1B3A),
    Color(0xFFA03464),
    '$_atividades/17_ouvindo_musica_oculos.png',
  ),
  festival(
    'Festivaleiro',
    'Uma pulseira nova por fim de semana.',
    Color(0xFF0F4B57),
    Color(0xFF218596),
    '$_atividades/20_no_festival.png',
  ),
  boteco(
    'Botequeiro',
    'Mais uma e a conta. Talvez duas.',
    Color(0xFF0D4A42),
    Color(0xFF1C8274),
    '$_expressoes/25_rindo_oculos.png',
  ),
  gastronomia(
    'Bom de garfo',
    'Escolhe o rolê pelo cardápio.',
    Color(0xFF174A2A),
    Color(0xFF2C7A48),
    '$_atividades/22_comendo_hamburguer.png',
  ),
  churrasco(
    'Fiscal da brasa',
    'Cuida da brasa e da resenha.',
    Color(0xFF4A1D1D),
    Color(0xFF8C3A32),
    '$_atividades/23_fazendo_churrasco.png',
  ),
  cafe(
    'Movido a café',
    'Começa o rolê mais cedo.',
    Color(0xFF46291D),
    Color(0xFF86543B),
    '$_atividades/24_servindo_cafe.png',
  ),
  aconchego(
    'Time cobertinha',
    'Prefere mesa no canto e papo bom.',
    Color(0xFF1B2F5C),
    Color(0xFF3F64B0),
    '$_atividades/26_enrolado_na_coberta.png',
  ),
  games(
    'Apelão',
    'Pede a revanche antes da conta.',
    Color(0xFF1E2A78),
    Color(0xFF4557C9),
    '$_atividades/28_jogando_com_headset.png',
  ),
  sobremesa(
    'Formiguinha',
    'Sempre tem espaço pro doce.',
    Color(0xFF5B1F4D),
    Color(0xFFA8468F),
    '$_atividades/25_comendo_doce.png',
  ),
  cinema(
    'Rato de cinema',
    'Pipoca grande e sessão das nove.',
    Color(0xFF33303D),
    Color(0xFF5E586F),
    '$_atividades/27_vendo_filme.png',
  ),
  leitura(
    'Modo zen',
    'Um canto quieto já é um rolê.',
    Color(0xFF23404A),
    Color(0xFF44707E),
    '$_atividades/29_lendo_de_oculos.png',
  ),
  treino(
    'Marombeiro',
    'O corre de manhã, o rolê depois.',
    Color(0xFF124A55),
    Color(0xFF22798A),
    '$_atividades/30_treinando.png',
  ),
  trilha(
    'Pé na trilha',
    'Rolê bom tem subida e vista.',
    Color(0xFF24482B),
    Color(0xFF40754A),
    '$_atividades/31_fazendo_trilha.png',
  ),
  viagem(
    'Mochileiro',
    'Todo fim de semana é passeio.',
    Color(0xFF1E3F6B),
    Color(0xFF4A7DBD),
    '$_atividades/32_viajando.png',
  ),
  rua(
    'Cria da rua',
    'Praça, pista e pôr do sol.',
    Color(0xFF3A2A5E),
    Color(0xFF6A50A3),
    '$_atividades/33_andando_de_skate.png',
  ),

  /// Ainda sem lugar favorito nem presença: o cartão convida a começar.
  nenhuma(
    'Qual é a sua vibe?',
    'Favorite lugares e vá em eventos pra descobrir.',
    Color(0xFF17112A),
    Color(0xFF4A4460),
    '$_expressoes/11_pensativo_2.png',
  );

  const Vibe(this.nome, this.frase, this.fundo, this.traco, this.mascote);

  /// A vibe gravada num perfil. Nula sem vibe ou com uma que esta versão do
  /// app ainda não conhece.
  static Vibe? byId(String? id) =>
      id == nenhuma.name ? null : values.asNameMap()[id];

  final String nome;
  final String frase;

  /// Cor do cartão e, um tom acima, a do desenho de fundo.
  final Color fundo;
  final Color traco;
  final String mascote;
}

/// O que o texto entrega, do mais específico para o mais geral: um bar de rock
/// "intimista" é do rock, não do aconchego.
final _porTexto = <(Vibe, RegExp)>[
  (
    Vibe.festival,
    RegExp(r'\b(festival|festivais|arraia\w*|farraial|junin[oa]s?)\b'),
  ),
  (
    Vibe.games,
    RegExp(
      r'\b(games?|gamers?|boardgames?|jogos de tabuleiro|sinuca|snooker|fliperamas?|arcade)\b',
    ),
  ),
  (Vibe.sertanejo, RegExp(r'\b(sertanej\w+|modao)\b')),
  (Vibe.rock, RegExp(r"\b(rock|metal|punk|pub irlandes)\b")),
  (Vibe.eletronico, RegExp(r'\b(eletronic[oa]s?|electro|techno|rave)\b')),
  (Vibe.churrasco, RegExp(r'\b(churrasc\w+|espetinhos?|espetos?|costelada)\b')),
  (
    Vibe.sobremesa,
    RegExp(
      r'\b(docerias?|confeitarias?|sobremesas?|sorveterias?|gelaterias?)\b',
    ),
  ),
  (Vibe.cinema, RegExp(r'\b(cinemas?|cineclube|filmes?)\b')),
  (
    Vibe.leitura,
    RegExp(r'\b(livrarias?|bibliotecas?|saraus?|poesias?|leituras?)\b'),
  ),
  (
    Vibe.treino,
    RegExp(r'\b(academias?|crossfit|corridas?|treinos?|yoga|pedal|ciclismo)\b'),
  ),
  (
    Vibe.trilha,
    RegExp(r'\b(trilhas?|cachoeiras?|ecoturismo|caminhadas?|camping)\b'),
  ),
  (Vibe.viagem, RegExp(r'\b(viage(m|ns)|excurs(ao|oes)|turismo|mirantes?)\b')),
  (Vibe.rua, RegExp(r'\b(skate|hip hop|batalha de rima|grafite)\b')),
  (Vibe.cafe, RegExp(r'\b(cafeterias?|cafes especiais|brunch)\b')),
  (
    Vibe.aconchego,
    RegExp(r'\b(aconchegantes?|acolhedor(a|es)?|intimistas?)\b'),
  ),
  (
    Vibe.boteco,
    RegExp(
      r'\b(botecos?|butiquim|botequim|chope?s?|cervejas?|cervejarias?|happy hour)\b',
    ),
  ),
];

Vibe? _vibeDoTexto(String text) {
  for (final (vibe, pattern) in _porTexto) {
    if (pattern.hasMatch(text)) return vibe;
  }
  return null;
}

/// A vibe de um lugar: a descrição decide e, sem pista nela, a categoria.
Vibe? vibeForPlace(PlaceModel place) {
  final category = _normalize(place.categoria);
  final text = _normalize('${place.nome} ${place.bio}');
  final byText = _vibeDoTexto(text);

  // Num restaurante a cerveja é acompanhamento.
  final restaurant =
      category == 'restaurant' || category.startsWith('restaurante');
  if (byText != null && !(restaurant && byText == Vibe.boteco)) return byText;
  if (restaurant) return Vibe.gastronomia;

  return switch (category) {
    'bar' => Vibe.boteco,
    'night_club' || 'balada' => Vibe.balada,
    'cafe' => Vibe.cafe,
    'park' => Vibe.trilha,
    _ => null,
  };
}

/// A vibe de um evento: o que ele diz de si, depois a do lugar onde acontece
/// ([venue]), depois a categoria.
Vibe? vibeForEvent(EventModel event, {PlaceModel? venue}) {
  final byText = _vibeDoTexto(
    _normalize('${event.titulo} ${event.informacoes} ${event.artistas}'),
  );
  if (byText != null) return byText;

  final byVenue = venue == null ? null : vibeForPlace(venue);
  if (byVenue != null) return byVenue;

  const party = {
    'festa',
    'party',
    'balada',
    'music',
    'musica',
    'show',
    'shows',
  };
  return party.contains(_normalize(event.categoria)) ? Vibe.balada : null;
}

/// A vibe da pessoa: a que mais se repete entre os [favorites]. No empate fica
/// a mais recente, para a escolha nova aparecer.
///
/// Sem favorito que diga algo vale a [saved], já gravada no perfil: os
/// favoritos ficam no aparelho, e quem troca de celular não perde a vibe.
///
/// As presenças em [events] só contam sem nenhuma das duas. Somadas,
/// passavam por cima da vibe que a pessoa acabou de tirar na caixa do
/// onboarding, que sai dos três lugares escolhidos.
///
/// [favorites] vem do mais antigo para o mais novo. [places] só serve para
/// achar o lugar dos eventos.
Vibe vibeOf({
  required List<PlaceModel> favorites,
  required List<EventModel> events,
  List<PlaceModel> places = const [],
  Vibe? saved,
}) {
  final byFavorites = _mostCommon(favorites.map(vibeForPlace));
  if (byFavorites != null) return byFavorites;
  if (saved != null) return saved;

  final venues = {
    for (final place in places)
      if (place.id != null) place.id!: place,
  };
  final byDate = [...events]
    ..sort((a, b) => a.dataDoEvento.compareTo(b.dataDoEvento));
  return _mostCommon(
        byDate.map((e) => vibeForEvent(e, venue: venues[e.placeId])),
      ) ??
      Vibe.nenhuma;
}

/// A que mais aparece; no empate, a última.
Vibe? _mostCommon(Iterable<Vibe?> vibes) {
  final points = <Vibe, int>{};
  Vibe? best;
  for (final vibe in vibes.nonNulls) {
    final total = points.update(vibe, (n) => n + 1, ifAbsent: () => 1);
    if (total >= (points[best] ?? 0)) best = vibe;
  }
  return best;
}

String _normalize(String text) => removeDiacritics(text.trim().toLowerCase());
