import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_providers.dart';
import '../terms/terms.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// The home tab, "Мої терміни": books to return and medicines that expire.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.onLinkLibraryCard});

  final VoidCallback onLinkLibraryCard;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// What to show; null shows everything.
  TermKind? _filter;

  void _showComingSoon() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Ця функція з’явиться скоро')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final terms = ref.watch(termsProvider);

    return Column(
      children: [
        _Header(onAddReminder: _showComingSoon),
        Expanded(child: terms.isEmpty ? _buildEmpty() : _buildList(terms)),
      ],
    );
  }

  Widget _buildList(List<Term> terms) {
    final shown = [
      for (final term in terms)
        if (_filter == null || term.kind == _filter) term,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildFilter('Усе', null),
            _buildFilter('Бібліотека', TermKind.book),
            _buildFilter('Ліки', TermKind.medicine),
          ],
        ),
        const SizedBox(height: 12),
        for (final term in shown) ...[
          _TermCard(key: ValueKey(term.id), term: term),
          const SizedBox(height: 12),
        ],
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              'Тут поки що порожньо',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        if (_filter != TermKind.book) ...[
          const SizedBox(height: 4),
          PrimaryButton(
            label: 'Додати ліки вручну',
            onPressed: _showComingSoon,
          ),
        ],
      ],
    );
  }

  Widget _buildFilter(String label, TermKind? kind) {
    final selected = _filter == kind;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = kind),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      labelStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.ink,
      ),
      backgroundColor: Colors.white,
      selectedColor: AppColors.green,
      side: BorderSide(color: selected ? AppColors.green : AppColors.outline),
      shape: const StadiumBorder(),
    );
  }

  Widget _buildEmpty() {
    final hasCard = ref.watch(currentUserProvider)?.libraryCard != null;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const CatAvatar(size: 152),
            const SizedBox(height: 24),
            const PageTitle('Поки що немає термінів'),
            const SizedBox(height: 12),
            Text(
              hasCard
                  ? 'Додайте ліки, і тут з’являться дати, про які варто '
                        'пам’ятати.'
                  : 'Додайте ліки або прив’яжіть читацький квиток, і тут '
                        'з’являться дати, про які варто пам’ятати.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: 'Додати ліки вручну',
              onPressed: _showComingSoon,
            ),
            if (!hasCard) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: widget.onLinkLibraryCard,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.ink,
                ),
                child: const Text(
                  'Прив’язати читацький квиток',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Coloured title bar that continues under the system status bar.
class _Header extends StatelessWidget {
  const _Header({required this.onAddReminder});

  final VoidCallback onAddReminder;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.header,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.paddingOf(context).top + 12,
        12,
        16,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Мої терміни',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.teal,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: onAddReminder,
            tooltip: 'Додати нагадування',
            color: AppColors.ink,
            iconSize: 28,
            icon: const Icon(Icons.notification_add_outlined),
          ),
        ],
      ),
    );
  }
}

class _TermCard extends ConsumerWidget {
  const _TermCard({super.key, required this.term});

  final Term term;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final isBook = term.kind == TermKind.book;
    final date =
        '${term.date.day.toString().padLeft(2, '0')}.'
        '${term.date.month.toString().padLeft(2, '0')}.${term.date.year}';

    return SectionCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Cover(isBook: isBook),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      term.title,
                      style: text.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _StatusBadge(
                      days: daysLeft(term.date, ref.watch(clockProvider)()),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          color: AppColors.green,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isBook ? 'Повернути до $date' : 'Придатні до $date',
                            style: text.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        SwitchListTile(
          title: Text('Нагадати за кілька днів', style: text.bodyMedium),
          value: term.remind,
          onChanged: (remind) => ref
              .read(termsProvider.notifier)
              .setReminder(term.id, remind: remind),
        ),
      ],
    );
  }
}

/// Drawn picture until real covers and photos are available.
class _Cover extends StatelessWidget {
  const _Cover({required this.isBook});

  final bool isBook;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 76,
      height: 104,
      decoration: BoxDecoration(
        color: isBook ? AppColors.teal : AppColors.blush,
        borderRadius: BorderRadius.circular(8),
        border: isBook ? null : Border.all(color: AppColors.cardBorder),
      ),
      child: Icon(
        isBook ? Icons.menu_book_rounded : Icons.medication_outlined,
        size: 40,
        color: isBook ? AppColors.header : AppColors.medicine,
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.days});

  /// From this many days on, the date is close enough to stand out.
  static const _soon = 14;

  final int days;

  @override
  Widget build(BuildContext context) {
    final (background, color) = switch (days) {
      < 0 => (AppColors.error, Colors.white),
      <= _soon => (AppColors.warning, AppColors.ink),
      _ => (AppColors.header, AppColors.teal),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        daysLeftText(days),
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
