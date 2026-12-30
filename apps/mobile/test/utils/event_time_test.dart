import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/models/event/event_model.dart';
import 'package:mobile/utils/event_time.dart';

EventModel evento({
  required DateTime inicio,
  DateTime? fim,
  String titulo = 'Festa',
  String local = 'Maringá',
}) => EventModel(
  id: 'e1',
  dataDoEvento: inicio,
  dataFimEvento: fim,
  titulo: titulo,
  categoria: 'Balada',
  localizacao: local,
  informacoes: '',
  artistas: '',
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
  });

  final agora = DateTime.now();

  group('janela do evento', () {
    test('isHappeningNow é verdadeiro entre início e fim', () {
      final e = evento(
        inicio: agora.subtract(const Duration(hours: 1)),
        fim: agora.add(const Duration(hours: 1)),
      );
      expect(e.isHappeningNow, isTrue);
      expect(e.isUpcoming, isTrue);
    });

    test('sem dataFim, assume janela padrão de 6h a partir do início', () {
      final dentro = evento(inicio: agora.subtract(const Duration(hours: 5)));
      final fora = evento(inicio: agora.subtract(const Duration(hours: 7)));

      expect(dentro.isHappeningNow, isTrue);
      expect(fora.isHappeningNow, isFalse);
      expect(fora.isUpcoming, isFalse);
    });

    test('evento que ainda não começou não está acontecendo agora', () {
      final e = evento(inicio: agora.add(const Duration(hours: 3)));
      expect(e.isHappeningNow, isFalse);
      expect(e.isUpcoming, isTrue);
    });
  });

  group('rótulo do dia', () {
    test('hoje e amanhã têm rótulo próprio', () {
      // Ancorado na meia-noite de hoje, não em `agora + 2h`: `dayLabel`
      // compara dia de calendário, então depois das 22h aquele offset caía no
      // dia seguinte e o teste reprovava por horário de execução, não por
      // regressão.
      final hoje = DateTime(
        agora.year,
        agora.month,
        agora.day,
      ).add(const Duration(hours: 22));
      expect(evento(inicio: hoje).dayLabel, 'Hoje');

      final amanha = DateTime(
        agora.year,
        agora.month,
        agora.day,
      ).add(const Duration(days: 1, hours: 22));
      expect(evento(inicio: amanha).dayLabel, 'Amanhã');
    });

    test('depois de amanhã vira dia da semana + dia do mês', () {
      final depois = DateTime(
        agora.year,
        agora.month,
        agora.day,
      ).add(const Duration(days: 4, hours: 22));
      final label = evento(inicio: depois).dayLabel;

      expect(label, isNot('Hoje'));
      expect(label, isNot('Amanhã'));
      // Caixa normal, sem o ponto que o `intl` põe na abreviação ('Qui 12').
      expect(label, matches(RegExp(r'^[A-ZÁ][a-zá]{2} \d{2}$')));
      expect(label, contains(depois.day.toString().padLeft(2, '0')));
    });
  });

  group('legenda do dia na agenda', () {
    DateTime daqui(int dias) => DateTime(
      agora.year,
      agora.month,
      agora.day,
    ).add(Duration(days: dias, hours: 22));

    test('hoje e amanhã pelo nome, a semana pelo dia', () {
      expect(evento(inicio: daqui(0)).dayCaption, 'hoje');
      expect(evento(inicio: daqui(1)).dayCaption, 'amanhã');

      // Sem '-feira': em coluna estreita ela só ocupa espaço.
      final quarto = evento(inicio: daqui(4)).dayCaption;
      expect(quarto, isNot(contains('-')));
      expect(
        ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'],
        contains(quarto),
      );
    });

    test('depois de uma semana, o mês situa melhor que o dia', () {
      expect(evento(inicio: daqui(30)).dayCaption, matches(r'^[a-zç]{3}$'));
    });
  });

  group('hora falada', () {
    test('hora cheia sem minutos, resto com dois dígitos', () {
      expect(formatHour(DateTime(2026, 1, 1, 22)), '22h');
      expect(formatHour(DateTime(2026, 1, 1, 21, 30)), '21h30');
      expect(formatHour(DateTime(2026, 1, 1, 9, 5)), '9h05');
    });
  });

  group('contagem regressiva', () {
    test('mostra horas quando falta mais de uma hora', () {
      final e = evento(
        inicio: DateTime.now().add(const Duration(hours: 3, minutes: 5)),
      );
      expect(e.countdownLabel, 'Começa em 3h');
    });

    test('mostra minutos quando falta menos de uma hora', () {
      // Meio minuto de folga: `inMinutes` trunca, e o tempo que o próprio
      // teste leva pra rodar não pode derrubar a asserção.
      final e = evento(
        inicio: DateTime.now().add(const Duration(minutes: 25, seconds: 30)),
      );
      expect(e.countdownLabel, 'Começa em 25 min');
    });

    test(
      'é nula quando falta mais de um dia — urgência sem lastro não vale',
      () {
        final e = evento(inicio: agora.add(const Duration(days: 2)));
        expect(e.countdownLabel, isNull);
      },
    );

    test('é nula depois que o evento começou', () {
      final e = evento(inicio: agora.subtract(const Duration(minutes: 10)));
      expect(e.countdownLabel, isNull);
    });
  });

  group('linha de metadado', () {
    test('junta dia, hora e local', () {
      final e = evento(
        inicio: DateTime(agora.year, agora.month, agora.day, 22, 30),
        local: 'Maringá',
      );

      expect(e.metaLine(), 'Hoje · 22h30 · Maringá');
      expect(e.metaLine(includeLocation: false), 'Hoje · 22h30');
    });

    test('sem o dia, quando o card já o afirmou por um adesivo', () {
      final e = evento(
        inicio: DateTime(agora.year, agora.month, agora.day, 22, 30),
        local: 'Maringá',
      );

      expect(e.metaLine(includeDay: false), '22h30 · Maringá');
    });

    test('omite o local quando a API não mandou', () {
      final e = evento(
        inicio: DateTime(agora.year, agora.month, agora.day, 20, 0),
        local: '',
      );
      expect(e.metaLine(), 'Hoje · 20h');
    });
  });

  group('formatDistance', () {
    test('metros arredondados em dezenas abaixo de 1km', () {
      expect(formatDistance(120), '120 m');
      expect(formatDistance(456), '460 m');
    });

    test('quilômetros com uma casa e vírgula acima de 1km', () {
      expect(formatDistance(1500), '1,5 km');
      expect(formatDistance(12340), '12,3 km');
    });

    test('sem distância, string vazia — nada de "0 m" na tela', () {
      expect(formatDistance(null), '');
      expect(formatDistance(0), '');
      expect(formatDistance(-5), '');
    });
  });

  group('saudação', () {
    test('acompanha a faixa do dia', () {
      expect(greetingForNow(DateTime(2026, 1, 1, 3)), 'Boa madrugada');
      expect(greetingForNow(DateTime(2026, 1, 1, 9)), 'Bom dia');
      expect(greetingForNow(DateTime(2026, 1, 1, 15)), 'Boa tarde');
      expect(greetingForNow(DateTime(2026, 1, 1, 22)), 'Boa noite');
    });
  });
}
