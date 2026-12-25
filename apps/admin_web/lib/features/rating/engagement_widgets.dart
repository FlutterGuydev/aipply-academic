import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// Ma'lumotni yuklaydi: skelet → kontent yoki xato ("Qayta urinish").
/// [builder] ga `reload` beriladi — amaldan keyin jim yangilash uchun.
class EngagementLoader<T> extends StatefulWidget {
  const EngagementLoader({
    super.key,
    required this.load,
    required this.builder,
    this.skeletonHeight = 240,
  });

  final Future<Result<T>> Function() load;
  final Widget Function(BuildContext context, T value, VoidCallback reload)
  builder;
  final double skeletonHeight;

  @override
  State<EngagementLoader<T>> createState() => _EngagementLoaderState<T>();
}

class _EngagementLoaderState<T> extends State<EngagementLoader<T>> {
  Result<T>? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant EngagementLoader<T> old) {
    super.didUpdateWidget(old);
    if (old.load != widget.load) _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _result = null);
    final r = await widget.load();
    if (mounted) setState(() => _result = r);
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    if (r == null) return AmsSkeleton(height: widget.skeletonHeight);
    return r.fold(
      (f) => AmsStateView(
        kind: f is NetworkFailure ? AmsStateKind.offline : AmsStateKind.error,
        title: "Ma'lumot yuklanmadi",
        message: f.message,
        actionLabel: 'Qayta urinish',
        onAction: _load,
      ),
      (v) => widget.builder(context, v, () => _load(silent: true)),
    );
  }
}

/// Ustoz profili sarlavhasidagi belgilar: o'quvchi bahosi va oy tangasi.
class EngagementBadges extends StatelessWidget {
  const EngagementBadges({super.key, required this.teacherId});

  final String teacherId;

  Future<Result<(RatingSummary, CoinStanding?)>> _load() async {
    final (rating, board) = await (
      GetIt.I<GetTeacherRating>()(teacherId),
      GetIt.I<GetCoinBoard>()(),
    ).wait;
    final f = rating.failureOrNull ?? board.failureOrNull;
    if (f != null) return Result.err(f);
    return Result.ok((
      rating.valueOrNull!,
      board.valueOrNull!.standingOf(teacherId),
    ));
  }

  @override
  Widget build(BuildContext context) =>
      EngagementLoader<(RatingSummary, CoinStanding?)>(
        load: _load,
        skeletonHeight: 24,
        builder: (context, v, _) {
          final (rating, coins) = v;
          return Wrap(
            spacing: AmsSpace.s8,
            runSpacing: AmsSpace.s4,
            children: [
              if (rating.count > 0)
                AmsBadge(
                  "${UzFormat.fixed1(rating.average)} · ${rating.count} baho",
                  key: const ValueKey('profile-rating'),
                  icon: LucideIcons.star,
                  tone: rating.isLow ? AmsTone.warning : AmsTone.success,
                ),
              if (coins != null)
                AmsBadge(
                  '${coins.coins} tanga · ${coins.rank}-o\'rin',
                  key: const ValueKey('profile-coins'),
                  icon: LucideIcons.coins,
                  tone: AmsTone.accent,
                ),
            ],
          );
        },
      );
}

/// "← Noyabr 2026 →" — oy almashtirgich.
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.month,
    required this.onChanged,
    this.canGoNext = true,
  });

  final DateTime month;
  final ValueChanged<DateTime> onChanged;
  final bool canGoNext;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        key: const ValueKey('month-prev'),
        tooltip: 'Oldingi oy',
        icon: const Icon(LucideIcons.chevronLeft),
        onPressed: () => onChanged(EngagementDates.previous(month)),
      ),
      Text(
        '${UzFormat.monthTitle(month)} ${month.year}',
        style: context.style(AmsText.bodySmallMedium),
      ),
      IconButton(
        key: const ValueKey('month-next'),
        tooltip: 'Keyingi oy',
        icon: const Icon(LucideIcons.chevronRight),
        onPressed: canGoNext
            ? () => onChanged(EngagementDates.next(month))
            : null,
      ),
    ],
  );
}
