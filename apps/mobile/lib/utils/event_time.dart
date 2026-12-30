import 'package:intl/intl.dart';
import 'package:mobile/models/event/event_model.dart';

/// Leitura temporal de um evento, na voz do produto.
///
/// Concentra num lugar só as perguntas que a interface faz o tempo todo — "é
/// hoje?", "já começou?", "que dia é isso?" — porque cada tela respondia por
/// conta própria com um `DateFormat` diferente, e o resultado era o mesmo
/// evento aparecendo como "QUI 12 SET  22:00" num card e "12/09" no outro.
///
/// Regra que atravessa tudo aqui: nada é afirmado sem dado. "ACONTECENDO
/// AGORA" só sai quando o horário realmente está dentro da janela do evento;
/// na ausência de `dataFimEvento`, assume-se uma janela padrão de 6h a partir
/// do início (a duração típica de um rolê noturno) em vez de fingir precisão
/// que a API não deu.
extension EventTime on EventModel {
  static const Duration _defaultDuration = Duration(hours: 6);

  DateTime get _end => dataFimEvento ?? dataDoEvento.add(_defaultDuration);

  bool get isToday => _isSameDay(dataDoEvento, DateTime.now());

  bool get isTomorrow =>
      _isSameDay(dataDoEvento, DateTime.now().add(const Duration(days: 1)));

  /// Já começou e ainda não terminou.
  bool get isHappeningNow {
    final now = DateTime.now();
    return now.isAfter(dataDoEvento) && now.isBefore(_end);
  }

  /// Ainda vai acontecer (inclui o que está rolando agora).
  bool get isUpcoming => DateTime.now().isBefore(_end);

  /// Rótulo curto do dia: 'Hoje', 'Amanhã' ou 'Qui 12'.
  String get dayLabel {
    if (isToday) return 'Hoje';
    if (isTomorrow) return 'Amanhã';
    return '${_capitalize(_shortWeekday(dataDoEvento))} '
        '${DateFormat('dd').format(dataDoEvento)}';
  }

  /// Legenda sob o número do dia na agenda: 'hoje', 'amanhã', 'quinta' dentro
  /// dos próximos sete dias e, daí em diante, o mês ('set') — depois de uma
  /// semana o dia da semana já não situa ninguém.
  String get dayCaption {
    if (isToday) return 'hoje';
    if (isTomorrow) return 'amanhã';
    if (dataDoEvento.difference(DateTime.now()).inDays.abs() < 7) {
      return _weekday(dataDoEvento);
    }
    return _shortMonth(dataDoEvento);
  }

  /// Hora de início como se fala: '22h', '21h30'.
  String get timeLabel => formatHour(dataDoEvento);

  /// Local sem deixar a sigla do estado sozinha na linha de baixo: em
  /// 'Zona 08, Maringá - PR', a quebra cai antes de 'Maringá'.
  String get placeLabel =>
      localizacao.replaceAll(' - ', '\u00A0\u2011\u00A0');

  /// Linha de detalhe de card: 'Hoje · 21h30 · Filin'.
  ///
  /// O dia sai da linha (`includeDay: false`) quando a composição já o
  /// afirmou de outro jeito — o card do trilho, por exemplo, cola um adesivo
  /// "Hoje"/"Rolando agora" no canto e não repete isso embaixo.
  String metaLine({bool includeDay = true, bool includeLocation = true}) => [
    if (includeDay) dayLabel,
    timeLabel,
    if (includeLocation && localizacao.isNotEmpty) placeLabel,
  ].join(' · ');

  /// Data por extenso, para tela de detalhe: 'Quinta, 12 de setembro'.
  String get fullDateLabel => _fullDate(dataDoEvento);

  /// Contagem regressiva curta, só quando faz sentido mostrar urgência real:
  /// 'Começa em 3h', 'Começa em 25 min'. Nulo se falta mais de um dia, se já
  /// começou ou se já acabou.
  String? get countdownLabel {
    final now = DateTime.now();
    if (!now.isBefore(dataDoEvento)) return null;

    final left = dataDoEvento.difference(now);
    if (left.inHours >= 24) return null;
    if (left.inHours >= 1) return 'Começa em ${left.inHours}h';
    return 'Começa em ${left.inMinutes} min';
  }
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Hora como se fala: '22h' na hora cheia, '21h30' no resto.
String formatHour(DateTime date) {
  final minutes = date.minute;
  if (minutes == 0) return '${date.hour}h';
  return '${date.hour}h${minutes.toString().padLeft(2, '0')}';
}

/// 'quinta' — sem o '-feira', que em lista só ocupa espaço.
String _weekday(DateTime date) =>
    DateFormat.EEEE('pt_BR').format(date).split('-').first;

/// 'qui' — o `intl` devolve com ponto ('qui.').
String _shortWeekday(DateTime date) =>
    DateFormat.E('pt_BR').format(date).replaceAll('.', '');

/// 'set'.
String _shortMonth(DateTime date) =>
    DateFormat.MMM('pt_BR').format(date).replaceAll('.', '');

String _fullDate(DateTime date) =>
    '${_capitalize(_weekday(date))}, '
    '${DateFormat("d 'de' MMMM", 'pt_BR').format(date)}';

String _capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// Saudação por faixa do dia, usada no cabeçalho da Home. Puramente derivada
/// do relógio do aparelho — não é personalização inventada.
String greetingForNow([DateTime? now]) {
  final hour = (now ?? DateTime.now()).hour;
  if (hour < 5) return 'Boa madrugada';
  if (hour < 12) return 'Bom dia';
  if (hour < 18) return 'Boa tarde';
  return 'Boa noite';
}

/// Data de hoje no cabeçalho da Home: 'Quinta, 12 de setembro'.
String todayStamp([DateTime? now]) => _fullDate(now ?? DateTime.now());

/// Distância legível a partir de metros, como a API entrega
/// (`PlaceModel.distancia`). Abaixo de 1 km mostra metros arredondados em
/// dezenas; acima, uma casa decimal.
String formatDistance(double? meters) {
  if (meters == null || meters <= 0) return '';
  if (meters < 1000) return '${(meters / 10).round() * 10} m';
  return '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}
