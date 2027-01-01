import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_providers.dart';
import '../auth/auth_repository.dart';
import '../router.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'library_card.dart';

/// The account tab: short at first, "Розгорнути список" opens the full one
/// with the library card and the whole menu.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({
    super.key,
    required this.onOpenNotifications,
    this.initiallyExpanded = false,
  });

  final VoidCallback onOpenNotifications;

  /// Opens the full version, where the library card is.
  final bool initiallyExpanded;

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  late bool _expanded = widget.initiallyExpanded;

  Future<void> _confirmSignOut() async {
    final repository = ref.read(authRepositoryProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Вийти з акаунта?'),
        content: const Text('Щоб увійти знову, знадобиться новий код із листа.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Вийти'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await repository.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    // For a moment after signing out, before the router leaves this screen.
    if (user == null) return const SizedBox.shrink();

    return ListView(
      // A new key starts the other version from the top.
      key: ValueKey(_expanded),
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Особистий кабінет',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 20),
        if (_expanded) ..._buildFull(user) else ..._buildShort(user),
      ],
    );
  }

  List<Widget> _buildShort(AppUser user) {
    final name = user.name;

    return [
      PageTitle(name == null ? 'Привіт!' : 'Привіт, $name!'),
      const SizedBox(height: 16),
      const CatAvatar(size: 104),
      const SizedBox(height: 16),
      const _Status(),
      const SizedBox(height: 28),
      Text(
        'ТермінОК',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 10),
      SectionCard(
        children: [
          const _ComingSoonTile(
            icon: Icons.menu_book_rounded,
            color: AppColors.green,
            title: 'Бібліотека',
          ),
          const Divider(height: 1),
          const _ComingSoonTile(
            icon: Icons.medication_outlined,
            color: AppColors.medicine,
            title: 'Ліки',
          ),
          const Divider(height: 1),
          _buildExpandTile(),
        ],
      ),
      const SizedBox(height: 20),
      SectionCard(
        children: [
          _buildPersonalDataTile(),
          const Divider(height: 1),
          _buildSignOutTile(),
        ],
      ),
    ];
  }

  List<Widget> _buildFull(AppUser user) {
    return [
      if (hasLargeText(context)) ...[
        const CatAvatar(size: 88),
        const SizedBox(height: 16),
        _buildNameAndEmail(user),
      ] else
        Row(
          children: [
            const CatAvatar(size: 88),
            const SizedBox(width: 16),
            Expanded(child: _buildNameAndEmail(user)),
          ],
        ),
      const SizedBox(height: 16),
      const _Status(),
      const SizedBox(height: 20),
      LibraryCard(number: user.libraryCard),
      const SizedBox(height: 20),
      SectionCard(
        children: [
          _buildPersonalDataTile(),
          const Divider(height: 1),
          const _ComingSoonTile(
            icon: Icons.settings_outlined,
            title: 'Налаштування',
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const _OneWord('Сповіщення'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: widget.onOpenNotifications,
          ),
          const Divider(height: 1),
          _buildSignOutTile(),
        ],
      ),
      const SizedBox(height: 20),
      SectionCard(children: [_buildExpandTile()]),
    ];
  }

  Widget _buildNameAndEmail(AppUser user) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LabeledValue(
          label: 'Ім’я',
          child: Text(user.name ?? 'Не вказано', style: text.bodyLarge),
        ),
        const SizedBox(height: 8),
        _LabeledValue(
          label: 'Email',
          child: FitText(user.email, style: text.bodyLarge),
        ),
      ],
    );
  }

  Widget _buildExpandTile() {
    return ListTile(
      title: Text(_expanded ? 'Згорнути список' : 'Розгорнути список'),
      trailing: Icon(
        _expanded
            ? Icons.keyboard_double_arrow_up_rounded
            : Icons.keyboard_double_arrow_down_rounded,
        color: AppColors.green,
      ),
      onTap: () => setState(() => _expanded = !_expanded),
    );
  }

  Widget _buildPersonalDataTile() {
    return ListTile(
      leading: const Icon(Icons.person_outline_rounded),
      title: const Text('Особисті дані'),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.go(Routes.personalData),
    );
  }

  Widget _buildSignOutTile() {
    return ListTile(
      leading: const Icon(Icons.logout_rounded),
      title: const Text('Вийти'),
      onTap: _confirmSignOut,
    );
  }
}

class _Status extends StatelessWidget {
  const _Status();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      const TextSpan(
        text: 'Статус: ',
        children: [
          TextSpan(
            text: '✓ Акаунт підтверджено',
            style: TextStyle(
              color: AppColors.greenOnBlush,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyLarge,
    );
  }
}

class _LabeledValue extends StatelessWidget {
  const _LabeledValue({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodyMedium?.copyWith(color: AppColors.muted)),
        child,
      ],
    );
  }
}

class _ComingSoonTile extends StatelessWidget {
  const _ComingSoonTile({
    required this.icon,
    required this.title,
    this.color,
  });

  final IconData icon;
  final String title;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    const soon = Text('Скоро');
    final largeText = hasLargeText(context);

    return ListTile(
      leading: Icon(icon, color: color),
      title: _OneWord(title),
      subtitle: largeText ? soon : null,
      trailing: largeText ? null : soon,
    );
  }
}

/// A single word of a menu row: shrinks instead of breaking in the middle.
class _OneWord extends StatelessWidget {
  const _OneWord(this.word);

  final String word;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(word, softWrap: false),
      ),
    );
  }
}
