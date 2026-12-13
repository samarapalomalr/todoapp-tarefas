import 'package:intl/intl.dart';

/// Utilitários de data usados no app inteiro.
///
/// As datas das tarefas são guardadas no banco como texto `yyyy-MM-dd`,
/// sempre no fuso local, para evitar problemas de UTC.

String _two(int n) => n.toString().padLeft(2, '0');

/// `2026-12-13`
String dateKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

/// Converte `yyyy-MM-dd` de volta para DateTime (meia-noite local).
DateTime parseDateKey(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// Remove horas/minutos (e converte datas UTC do calendário para locais).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime today() => dateOnly(DateTime.now());

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "Hoje", "Amanhã", "Ontem" ou "Sáb, 13 de dez".
String friendlyDay(DateTime d, {DateTime? now}) {
  final base = dateOnly(now ?? DateTime.now());
  final diff = dateOnly(d).difference(base).inDays;
  if (diff == 0) return 'Hoje';
  if (diff == 1) return 'Amanhã';
  if (diff == -1) return 'Ontem';
  return capitalize(DateFormat("EEE, d 'de' MMM", 'pt_BR').format(d).replaceAll('.', ''));
}

/// "Sábado, 13 de dezembro"
String longDate(DateTime d) => capitalize(DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(d));

/// "13/12"
String shortDate(DateTime d) => DateFormat('dd/MM', 'pt_BR').format(d);

/// "sáb"
String weekdayShort(DateTime d) => DateFormat('EEE', 'pt_BR').format(d).replaceAll('.', '');

const weekdayNames = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];

String greeting([DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  if (h < 12) return 'Bom dia';
  if (h < 18) return 'Boa tarde';
  return 'Boa noite';
}

/// "dezembro de 2026"
String longMonth(DateTime d) => DateFormat("MMMM 'de' yyyy", 'pt_BR').format(d);
