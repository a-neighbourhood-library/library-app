import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'account_screen.dart';
import 'home_screen.dart';

/// Holds the bottom menu and opens on the home tab, "Мої терміни".
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  static const _homeTab = 0;
  static const _notificationsTab = 2;
  static const _accountTab = 3;

  int _tab = _homeTab;

  /// The home tab sent the user to the library card in the account tab.
  bool _openLibraryCard = false;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: withInterBody(Theme.of(context)),
      child: Scaffold(
        backgroundColor: AppColors.blush,
        body: SafeArea(
          // The coloured header of the home tab goes under the status bar.
          top: _tab != _homeTab,
          child: switch (_tab) {
            _homeTab => HomeScreen(
              onLinkLibraryCard: () => setState(() {
                _tab = _accountTab;
                _openLibraryCard = true;
              }),
            ),
            1 => const _ComingSoon('Розділи'),
            _notificationsTab => const _ComingSoon('Сповіщення'),
            _ => AccountScreen(
              initiallyExpanded: _openLibraryCard,
              onOpenNotifications: () =>
                  setState(() => _tab = _notificationsTab),
            ),
          },
        ),
        bottomNavigationBar: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: Colors.white,
              elevation: 0,
              indicatorColor: Colors.transparent,
              iconTheme: WidgetStateProperty.resolveWith(
                (states) => IconThemeData(color: _colorFor(states), size: 26),
              ),
              labelTextStyle: WidgetStateProperty.resolveWith(
                (states) => _labelStyle(context).copyWith(
                  color: _colorFor(states),
                  fontWeight: states.contains(WidgetState.selected)
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxLabelScale(context),
              child: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (tab) => setState(() {
                  _tab = tab;
                  _openLibraryCard = false;
                }),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Головна',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view_rounded),
                    label: 'Розділи',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.notifications_outlined),
                    selectedIcon: Icon(Icons.notifications_rounded),
                    label: 'Сповіщення',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'Кабінет',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextStyle _labelStyle(BuildContext context) => TextStyle(
    fontFamily: Theme.of(context).textTheme.titleMedium?.fontFamily,
    fontSize: 12,
    letterSpacing: 0,
  );

  /// How much the labels can grow before the longest one breaks in two.
  double _maxLabelScale(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(
        text: 'Сповіщення',
        style: _labelStyle(context).copyWith(fontWeight: FontWeight.w700),
      ),
      textDirection: Directionality.of(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    final available = MediaQuery.sizeOf(context).width / 4 - 4;
    return (available / width).clamp(0.8, 1.3).toDouble();
  }

  Color _colorFor(Set<WidgetState> states) =>
      states.contains(WidgetState.selected) ? AppColors.green : AppColors.ink;
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: text.titleLarge),
          const SizedBox(height: 8),
          Text('Цей розділ з’явиться скоро', style: text.bodyLarge),
        ],
      ),
    );
  }
}
