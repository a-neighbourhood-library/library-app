import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Scrollable page with a centred column, used by all sign-in screens.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    this.title,
    this.showBack = false,
    this.offline = false,
    this.bottom,
    required this.children,
  });

  final String? title;
  final bool showBack;

  /// Shows the "no internet" strip at the top.
  final bool offline;

  /// Stays at the bottom of the screen, above the keyboard.
  final Widget? bottom;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final bottom = this.bottom;

    return Scaffold(
      appBar: showBack
          ? AppBar(title: title == null ? null : Text(title))
          : null,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (offline) const NetworkBanner(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                ),
                if (bottom != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                    child: bottom,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CatAvatar extends StatelessWidget {
  const CatAvatar({super.key, this.size = 112});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Image.asset(
        'assets/images/cat.png',
        width: size,
        height: size,
        excludeFromSemantics: true,
      ),
    );
  }
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key, this.color = AppColors.green});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        color: color,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

/// Main button of a screen; shows a spinner and ignores taps while [busy].
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text(label),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.error),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Red strip at the top of a screen after a request failed offline.
class NetworkBanner extends StatelessWidget {
  const NetworkBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        color: AppColors.networkBanner,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: const Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: Colors.black),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Відсутній зв’язок з інтернетом. Перевірте мережу.',
                style: TextStyle(color: Colors.black),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen message with a button to try again.
class ProblemPage extends StatelessWidget {
  const ProblemPage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
    this.busy = false,
    this.secondary,
  });

  final IconData icon;
  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;
  final bool busy;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secondary = this.secondary;

    return FormPage(
      children: [
        const SizedBox(height: 80),
        Icon(icon, size: 104, color: AppColors.error),
        const SizedBox(height: 32),
        PageTitle(title, color: AppColors.ink),
        const SizedBox(height: 16),
        Text(message, textAlign: TextAlign.center, style: text.bodyLarge),
        const SizedBox(height: 56),
        PrimaryButton(label: retryLabel, busy: busy, onPressed: onRetry),
        if (secondary != null) ...[
          const SizedBox(height: 8),
          Center(child: secondary),
        ],
      ],
    );
  }
}

/// White card with rounded corners that holds list rows.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: Column(children: children),
    );
  }
}
