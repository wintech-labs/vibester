import 'package:intl/intl.dart';

/// Tempo relativo curto em pt-BR: 'agora', 'há 5 min', 'há 2h', 'há 3 dias',
/// e uma data curta ('1 de mar') depois de uma semana.
String formatRelativeTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  final diff = DateTime.now().difference(local);

  if (diff.inSeconds < 60) return 'agora';
  if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'há ${diff.inHours}h';
  if (diff.inDays == 1) return 'há 1 dia';
  if (diff.inDays < 7) return 'há ${diff.inDays} dias';

  return DateFormat("d 'de' MMM", 'pt_BR').format(local).replaceAll('.', '');
}
