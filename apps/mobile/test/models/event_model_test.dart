import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/event/event_model.dart';

void main() {
  test('hora em UTC da API vira a hora do aparelho', () {
    final event = EventModel.fromJson({
      'name': 'Baile Neon',
      'startDate': '2026-09-13T01:30:00.000Z',
      'endDate': '2026-09-13T06:00:00.000Z',
    });

    expect(event.dataDoEvento.isUtc, isFalse);
    expect(event.dataFimEvento!.isUtc, isFalse);
    expect(event.dataDoEvento, DateTime.utc(2026, 9, 13, 1, 30).toLocal());
  });
}
