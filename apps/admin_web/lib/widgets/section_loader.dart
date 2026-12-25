import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Bitta bo'lim ma'lumoti (Yuklama, KPI, …): yuklash, xato, qayta urinish.
sealed class SectionState<T> {
  const SectionState();
}

final class SectionLoading<T> extends SectionState<T> {
  const SectionLoading();
}

final class SectionLoaded<T> extends SectionState<T> {
  const SectionLoaded(this.value);
  final T value;
}

final class SectionFailed<T> extends SectionState<T> {
  const SectionFailed(this.failure);
  final Failure failure;
}

class SectionCubit<T> extends Cubit<SectionState<T>> {
  SectionCubit(this._load) : super(SectionLoading<T>());

  final Future<Result<T>> Function() _load;

  /// [silent] — amal bajarilgandan keyin: eski ma'lumot ekranda qoladi.
  Future<void> load({bool silent = false}) async {
    if (!silent) emit(SectionLoading<T>());
    final r = await _load();
    if (isClosed) return;
    emit(r.fold(SectionFailed<T>.new, SectionLoaded<T>.new));
  }
}

/// Kartalar orasidagi standart oraliq.
const gap = SizedBox(width: AmsSpace.s16, height: AmsSpace.s16);

/// Bo'lim ma'lumotini yuklaydi: skelet → kontent yoki xato/bo'sh holat.
class SectionLoader<T> extends StatelessWidget {
  const SectionLoader({
    super.key,
    required this.load,
    required this.builder,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final Future<Result<T>> Function() load;
  final Widget Function(BuildContext context, T value) builder;

  /// [NotFoundFailure] — bu ustozda shu bo'lim uchun ma'lumot yo'q.
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SectionCubit<T>(load)..load(),
    child: BlocBuilder<SectionCubit<T>, SectionState<T>>(
      builder: (context, s) => switch (s) {
        SectionLoading() => const AmsSkeleton(height: 240),
        SectionFailed(failure: NotFoundFailure()) => AmsStateView(
          kind: AmsStateKind.empty,
          title: emptyTitle,
          message: emptyMessage,
        ),
        SectionFailed(:final failure) => AmsStateView(
          kind: failure is NetworkFailure
              ? AmsStateKind.offline
              : AmsStateKind.error,
          title: "Ma'lumot yuklanmadi",
          message: failure.message,
          actionLabel: 'Qayta urinish',
          onAction: () => context.read<SectionCubit<T>>().load(),
        ),
        SectionLoaded(:final value) => builder(context, value),
      },
    ),
  );
}

/// Keng ekranda yonma-yon, torida ustma-ust.
Widget pairLayout(Widget a, Widget b, {int flexA = 3, int flexB = 2}) =>
    LayoutBuilder(
      // IntrinsicHeight emas: ichidagi jadvallar LayoutBuilder ishlatadi.
      builder: (context, c) => c.maxWidth >= 1000
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: flexA, child: a),
                gap,
                Expanded(flex: flexB, child: b),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [a, gap, b],
            ),
    );

/// KPI kartalari qatori: 4/2/1 ustun.
Widget cardRow(List<Widget> cards) => LayoutBuilder(
  builder: (context, c) {
    final cols = c.maxWidth >= 1000
        ? cards.length
        : c.maxWidth >= 560
        ? 2
        : 1;
    const spacing = AmsSpace.s16;
    final w = (c.maxWidth - spacing * (cols - 1)) / cols;
    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: [for (final card in cards) SizedBox(width: w, child: card)],
    );
  },
);
