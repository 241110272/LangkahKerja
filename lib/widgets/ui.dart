import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../models/account.dart';
import '../services/auth.dart';
import '../theme.dart';
import '../screens/privacy.dart';
import 'brand.dart';

class ShellDestination {
  const ShellDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AppShellScaffold extends StatelessWidget {
  const AppShellScaffold({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.body,
    this.actions = const [],
  });

  final List<ShellDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 840;
      if (wide) {
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onSelect,
                  labelType: NavigationRailLabelType.all,
                  groupAlignment: -0.35,
                  destinations: [
                    for (final item in destinations)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: Text(item.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: Column(
                        children: [
                          AppHeader(actions: actions),
                          Expanded(child: body),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              AppHeader(actions: actions),
              Expanded(child: body),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: railColor,
            border: Border(top: BorderSide(color: line)),
          ),
          child: SafeArea(
            top: false,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: onSelect,
                destinations: [
                  for (final item in destinations)
                    NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: item.label,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.actions = const []});
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 12, 6),
    child: Row(
      children: [
        const Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(fit: BoxFit.scaleDown, child: Brand()),
          ),
        ),
        ...actions,
      ],
    ),
  );
}

/// Full-width section switch with fixed-width segments. The selected check
/// icon is disabled so choosing another segment never changes the control's
/// width or shifts the surrounding layout.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelectionChanged,
    this.expanded = true,
    this.compact = false,
  });

  final List<ButtonSegment<T>> segments;
  final Set<T> selected;
  final ValueChanged<Set<T>> onSelectionChanged;
  final bool expanded;
  final bool compact;

  @override
  Widget build(BuildContext context) => SegmentedButton<T>(
    segments: segments,
    selected: selected,
    onSelectionChanged: onSelectionChanged,
    showSelectedIcon: false,
    expandedInsets: expanded ? EdgeInsets.zero : null,
    style: SegmentedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: muted,
      selectedBackgroundColor: sage,
      selectedForegroundColor: pine,
      side: const BorderSide(color: line),
      minimumSize: Size(compact ? 0 : 48, compact ? 38 : 48),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 14,
        vertical: compact ? 6 : 10,
      ),
      textStyle: TextStyle(
        fontFamily: 'Manrope',
        fontSize: compact ? 12 : 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: subtitle == null
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppText.display,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 5),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 13,
                  color: muted,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 12), trailing!],
    ],
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.action,
    this.badge,
  });
  final String title;
  final String? subtitle;
  final Widget? action;
  final Widget? badge;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: AppText.section,
                  ),
                ),
                if (badge != null) ...[const SizedBox(width: 8), badge!],
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: const TextStyle(fontSize: 12, color: muted),
              ),
            ],
          ],
        ),
      ),
      ?action,
    ],
  );
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color = Colors.white,
    this.gradient,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    final isDark = gradient != null || color == pine || color == pineDark;
    final content = onTap == null
        ? Padding(padding: padding, child: child)
        : InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: isDark || color != Colors.white ? null : cardShadow,
      ),
      child: Material(
        color: gradient == null ? color : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: isDark ? BorderSide.none : const BorderSide(color: line),
        ),
        clipBehavior: Clip.antiAlias,
        child: gradient == null
            ? content
            : Ink(
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: radius,
                ),
                child: content,
              ),
      ),
    );
  }
}

class MenuTile extends StatelessWidget {
  const MenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailingBadge,
    this.iconBg = sage,
    this.iconColor = pine,
    this.titleColor,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailingBadge;
  final Color iconBg;
  final Color iconColor;
  final Color? titleColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: titleColor ?? ink,
                      ),
                    ),
                    ?trailingBadge,
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, size: 20, color: muted),
        ],
      ),
    ),
  );
}

class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.color,
    this.backgroundColor = sage,
    this.minHeight = 8,
  });
  final double value;
  final Color? color;
  final Color backgroundColor;
  final double minHeight;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: LinearProgressIndicator(
      value: value.clamp(0.0, 1.0),
      minHeight: minHeight,
      backgroundColor: backgroundColor,
      color: color ?? pine,
    ),
  );
}

enum BadgeTone { neutral, info, success, warning, danger, honey }

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone});
  final String label;
  final BadgeTone? tone;

  BadgeTone get _resolvedTone {
    if (tone != null) return tone!;
    return switch (label) {
      'Diterima' => BadgeTone.success,
      'Ditolak' => BadgeTone.danger,
      'Wawancara' ||
      'Interview' ||
      'Sudah dilamar' ||
      'Tes' ||
      'Tes seleksi' ||
      'Tes Seleksi' => BadgeTone.info,
      'Ditinjau' || 'Akan dilamar' || 'Contoh' => BadgeTone.warning,
      _ => BadgeTone.neutral,
    };
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (_resolvedTone) {
      BadgeTone.success => (successSoft, successColor),
      BadgeTone.danger => (dangerSoft, dangerColor),
      BadgeTone.info => (infoSoft, infoColor),
      BadgeTone.warning => (warningSoft, warningColor),
      BadgeTone.honey => (honey, pineDark),
      BadgeTone.neutral => (sage, pine),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class InfoNotice extends StatelessWidget {
  const InfoNotice({
    super.key,
    required this.text,
    this.icon = Icons.info_outline_rounded,
    this.tone = BadgeTone.neutral,
  });
  final String text;
  final IconData icon;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      BadgeTone.success => (successSoft, successColor),
      BadgeTone.danger => (dangerSoft, dangerColor),
      BadgeTone.info => (infoSoft, infoColor),
      BadgeTone.warning => (warningSoft, warningColor),
      BadgeTone.honey => (honey.withValues(alpha: .55), pineDark),
      BadgeTone.neutral => (sage.withValues(alpha: .65), pine),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, height: 1.5, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: line),
    ),
    child: Column(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: sage,
          child: Icon(icon, size: 28, color: pine),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted, fontSize: 12, height: 1.55),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 18),
          FilledButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
        if (secondaryLabel != null && onSecondary != null) ...[
          const SizedBox(height: 4),
          TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
        ],
      ],
    ),
  );
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: dangerColor,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;

/// Shared logout and delete-account actions used by both role profiles.
class AccountActions extends StatelessWidget {
  const AccountActions({super.key, required this.auth});
  final AuthController auth;

  Future<void> _logout(BuildContext context) async {
    final yes = await confirmAction(
      context,
      title: 'Keluar dari akun?',
      message:
          'Data akunmu tetap tersimpan di perangkat ini dan bisa dibuka lagi setelah masuk kembali.',
      confirmLabel: 'Keluar',
    );
    if (yes == true) await auth.signOut();
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final password = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus akun?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Akun, data lamaran atau lowongan, dan profil akan dihapus dari perangkat ini. Tindakan ini tidak dapat dibatalkan.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Masukkan kata sandi untuk konfirmasi',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: dangerColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus akun'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await auth.deleteAccount(password.text);
    } on AuthException catch (error) {
      if (context.mounted) showSnack(context, error.message);
    } catch (_) {
      if (context.mounted) {
        showSnack(context, 'Akun belum dapat dihapus. Coba lagi.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => _logout(context),
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Keluar'),
        ),
      ),
      const SizedBox(height: 6),
      Center(
        child: TextButton(
          onPressed: () => _deleteAccount(context),
          style: TextButton.styleFrom(foregroundColor: dangerColor),
          child: const Text('Hapus akun'),
        ),
      ),
    ],
  );
}

/// Shared support/settings tiles used by both role profiles.
class SupportTiles extends StatelessWidget {
  const SupportTiles({super.key});

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      children: [
        MenuTile(
          icon: Icons.privacy_tip_outlined,
          title: 'Kebijakan privasi',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const PrivacyPage()),
          ),
        ),
        const Divider(indent: 16, endIndent: 16),
        MenuTile(
          icon: Icons.mail_outline_rounded,
          title: 'Hubungi dukungan',
          subtitle: AppConfig.supportEmail,
          onTap: () async {
            final uri = Uri(
              scheme: 'mailto',
              path: AppConfig.supportEmail,
              queryParameters: {'subject': 'Bantuan LangkahKerja'},
            );
            try {
              if (!await launchUrl(uri)) throw StateError('No email app');
            } catch (_) {
              if (!context.mounted) return;
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Hubungi tim LangkahKerja'),
                  content: const SelectableText(
                    'Kirim email ke ${AppConfig.supportEmail}. Jangan sertakan kata sandi atau kode OTP.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Tutup'),
                    ),
                  ],
                ),
              );
            }
          },
        ),
        const Divider(indent: 16, endIndent: 16),
        MenuTile(
          icon: Icons.info_outline_rounded,
          title: 'Tentang LangkahKerja',
          onTap: () => showAboutDialog(
            context: context,
            applicationName: 'LangkahKerja',
            applicationVersion: '1.5.1',
            applicationLegalese: '© 2026 Benelovent · GPL-3.0',
            children: const [
              SizedBox(height: 16),
              Text(
                'Aplikasi pencarian kerja, pencatatan lamaran, dan pengelolaan rekrutmen.',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
