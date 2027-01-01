import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../auth/test_auth_repository.dart';

enum TermKind { book, medicine }

/// Something with a date to remember: a book to return or a medicine that
/// expires.
typedef Term = ({
  String id,
  TermKind kind,
  String title,
  DateTime date,
  bool remind,
});

/// Whole calendar days from [now] to [date]; negative when it has passed.
int daysLeft(DateTime date, DateTime now) => DateTime.utc(
  date.year,
  date.month,
  date.day,
).difference(DateTime.utc(now.year, now.month, now.day)).inDays;

/// For example "Залишилося 14 днів".
String daysLeftText(int days) {
  if (days < 0) return 'Прострочено';
  if (days == 0) return 'Останній день';
  final lastTwo = days % 100;
  final last = days % 10;
  final isTeen = lastTwo >= 11 && lastTwo <= 14;
  if (last == 1 && !isTeen) return 'Залишився $days день';
  if (last >= 2 && last <= 4 && !isTeen) return 'Залишилося $days дні';
  return 'Залишилося $days днів';
}

// TODO: load the real books and medicines from Supabase. Until then the list
// is empty, except for two examples in the test login mode.
final initialTermsProvider = Provider<List<Term>>((ref) {
  if (!useTestLogin) return const [];
  final now = ref.watch(clockProvider)();
  return [
    (
      id: 'book',
      kind: TermKind.book,
      title: 'Кобзар',
      date: DateTime(now.year, now.month, now.day - 3),
      remind: false,
    ),
    (
      id: 'medicine',
      kind: TermKind.medicine,
      title: 'Парацетамол',
      date: DateTime(now.year, now.month, now.day + 14),
      remind: true,
    ),
  ];
});

final termsProvider = NotifierProvider<Terms, List<Term>>(Terms.new);

class Terms extends Notifier<List<Term>> {
  @override
  List<Term> build() => ref.watch(initialTermsProvider);

  /// Only remembers the choice; notifications are not sent yet.
  void setReminder(String id, {required bool remind}) {
    state = [
      for (final term in state)
        if (term.id == id)
          (
            id: term.id,
            kind: term.kind,
            title: term.title,
            date: term.date,
            remind: remind,
          )
        else
          term,
    ];
  }
}
