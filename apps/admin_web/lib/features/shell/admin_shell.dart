import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import 'global_search.dart';
import 'notifications_drawer.dart';
import 'shell_cubit.dart';

/// Admin web shell: chapda sidebar, tepada qidiruv, filial, bildirishnoma, foydalanuvchi.
class AdminShell extends StatelessWidget {
  const AdminShell({super.key, required this.module, required this.child});

  final AdminModule module;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final user = context.read<SessionCubit>().user!;
    return BlocProvider(
      create: (_) =>
          ShellCubit(GetIt.I(), GetIt.I(), GetIt.I(), user.id)..init(),
      child: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 1024;
          final sidebar = BlocBuilder<ShellCubit, ShellState>(
            buildWhen: (a, b) => a.badges != b.badges,
            builder: (context, s) => AmsSidebar(
              header: const AmsLogo(onDark: true),
              sections: AdminModule.sections(s.badges),
              selectedId: module.name,
              onSelect: (id) {
                if (compact) Navigator.of(context).maybePop();
                context.go(AdminModule.values.byName(id).path);
              },
            ),
          );
          return _CountersOnNavigate(
            module: module,
            child: Scaffold(
              drawer: compact ? Drawer(width: 240, child: sidebar) : null,
              body: Row(
                children: [
                  if (!compact) sidebar,
                  Expanded(
                    child: Column(
                      children: [
                        _TopBar(compact: compact),
                        Expanded(child: child),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Bo'limdan bo'limga o'tganda menyu raqamlari qayta hisoblanadi
/// (masalan, vazifa tasdiqlangach "Vazifalar" yonidagi son kamayadi).
class _CountersOnNavigate extends StatefulWidget {
  const _CountersOnNavigate({required this.module, required this.child});

  final AdminModule module;
  final Widget child;

  @override
  State<_CountersOnNavigate> createState() => _CountersOnNavigateState();
}

class _CountersOnNavigateState extends State<_CountersOnNavigate> {
  @override
  void didUpdateWidget(_CountersOnNavigate old) {
    super.didUpdateWidget(old);
    if (old.module != widget.module) {
      context.read<ShellCubit>().refreshCounters();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => _bar(context, box.maxWidth < 960),
    );
  }

  /// [narrow] — 1024px atrofida: "Demo" belgisi va ism yashiriladi, toshmaydi.
  Widget _bar(BuildContext context, bool narrow) {
    final c = context.ams;
    final session = context.read<SessionCubit>();
    final user = session.user!;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AmsSpace.s24),
      decoration: BoxDecoration(
        color: c.bgSurface,
        border: Border(bottom: BorderSide(color: c.borderDefault)),
      ),
      child: Row(
        children: [
          if (compact)
            IconButton(
              tooltip: 'Menyu',
              icon: const Icon(LucideIcons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          Flexible(
            flex: 3,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: SizedBox(
                height: 40,
                child: TextField(
                  style: context.style(AmsText.bodySmall),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (q) => showGlobalSearch(context, q),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Ustoz, guruh yoki dars qidirish',
                    hintStyle: context.style(
                      AmsText.bodySmall,
                      color: c.textSecondary,
                    ),
                    prefixIcon: Icon(
                      LucideIcons.search,
                      size: 16,
                      color: c.textSecondary,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AmsRadius.all(AmsRadius.control),
                      borderSide: BorderSide(color: c.borderStrong),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AmsRadius.all(AmsRadius.control),
                      borderSide: BorderSide(color: c.brandPrimary, width: 2),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          if (GetIt.I<Backend>().isDemo && !narrow) ...[
            const AmsBadge("Demo ma'lumot", tone: AmsTone.accent),
            const SizedBox(width: AmsSpace.s16),
          ],
          const _BranchPicker(),
          const SizedBox(width: AmsSpace.s8),
          BlocBuilder<ShellCubit, ShellState>(
            buildWhen: (a, b) => a.unread != b.unread,
            builder: (context, s) => IconButton(
              tooltip: 'Bildirishnomalar',
              onPressed: () async {
                await showNotificationsDrawer(context, user.id);
                if (context.mounted) {
                  context.read<ShellCubit>().refreshCounters();
                }
              },
              icon: Badge(
                isLabelVisible: s.unread > 0,
                smallSize: 8,
                backgroundColor: c.chartDanger,
                child: Icon(LucideIcons.bell, size: 20, color: c.textPrimary),
              ),
            ),
          ),
          const SizedBox(width: AmsSpace.s8),
          PopupMenuButton<String>(
            tooltip: 'Hisob',
            position: PopupMenuPosition.under,
            onSelected: (v) async {
              if (v == 'logout') await session.signOut();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'logout', child: Text('Chiqish')),
            ],
            child: Row(
              children: [
                AmsAvatar(user.initials, size: 36),
                if (!compact && !narrow) ...[
                  const SizedBox(width: AmsSpace.s8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.style(AmsText.label),
                        ),
                        Text(
                          user.positionLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.style(
                            AmsText.caption,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchPicker extends StatelessWidget {
  const _BranchPicker();

  static const _all = '__all__';

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return BlocBuilder<ShellCubit, ShellState>(
      builder: (context, s) => PopupMenuButton<String>(
        tooltip: 'Filial',
        position: PopupMenuPosition.under,
        onSelected: (id) =>
            context.read<ShellCubit>().selectBranch(id == _all ? null : id),
        itemBuilder: (_) => [
          CheckedPopupMenuItem(
            value: _all,
            checked: s.branchId == null,
            child: const Text('Barcha filiallar'),
          ),
          for (final b in s.branches)
            CheckedPopupMenuItem(
              value: b.id,
              checked: s.branchId == b.id,
              child: Text(b.name),
            ),
        ],
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: AmsSpace.s12),
          decoration: BoxDecoration(
            border: Border.all(color: c.borderStrong),
            borderRadius: AmsRadius.all(AmsRadius.control),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.mapPin, size: 16, color: c.textSecondary),
              const SizedBox(width: AmsSpace.s8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  s.branchLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.style(AmsText.label),
                ),
              ),
              const SizedBox(width: AmsSpace.s4),
              Icon(LucideIcons.chevronDown, size: 16, color: c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
