import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Bitta manbadan yuklanadigan sahifa holati.
sealed class Load<T> {
  const Load();
}

final class Loading<T> extends Load<T> {
  const Loading();
}

final class Loaded<T> extends Load<T> {
  const Loaded(this.value);
  final T value;
}

final class LoadFailed<T> extends Load<T> {
  const LoadFailed(this.failure);
  final Failure failure;
}

/// Ro'yxat yoki sahifa ma'lumotini yuklaydi. [silent] — eski ma'lumot
/// ko'rinib turadi, skelet chiqmaydi (amal bajarilgandan keyin yangilash).
class LoadCubit<T> extends Cubit<Load<T>> {
  LoadCubit(this._fetch) : super(Loading<T>());

  final Future<Result<T>> Function() _fetch;

  T? get value => switch (state) {
    Loaded<T>(:final value) => value,
    _ => null,
  };

  Future<void> load({bool silent = false}) async {
    if (!silent || state is! Loaded<T>) emit(Loading<T>());
    final r = await _fetch();
    if (isClosed) return;
    emit(r.fold(LoadFailed<T>.new, Loaded<T>.new));
  }
}

/// Internet yo'q / server xatosi — qayta urinish tugmasi bilan.
class FailureView extends StatelessWidget {
  const FailureView({super.key, required this.failure, required this.onRetry});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = failure is NetworkFailure;
    return Padding(
      padding: const EdgeInsets.all(AmsSpace.s16),
      child: Center(
        child: AmsStateView(
          kind: switch (failure) {
            NetworkFailure() => AmsStateKind.offline,
            NotFoundFailure() => AmsStateKind.empty,
            _ => AmsStateKind.error,
          },
          title: offline ? "Internet yo'q" : "Ma'lumot yuklanmadi",
          message: failure.message,
          actionLabel: offline ? 'Qayta ulanish' : 'Qayta urinish',
          onAction: onRetry,
        ),
      ),
    );
  }
}

/// [LoadCubit] holatini chizadi: skelet → ma'lumot yoki xato.
class LoadBuilder<T> extends StatelessWidget {
  const LoadBuilder({super.key, required this.builder, this.skeleton});

  final Widget Function(BuildContext context, T value) builder;
  final Widget? skeleton;

  @override
  Widget build(BuildContext context) => BlocBuilder<LoadCubit<T>, Load<T>>(
    builder: (context, state) => switch (state) {
      Loading<T>() => skeleton ?? const ListSkeleton(),
      LoadFailed<T>(:final failure) => FailureView(
        failure: failure,
        onRetry: () => context.read<LoadCubit<T>>().load(),
      ),
      Loaded<T>(:final value) => builder(context, value),
    },
  );
}

/// Kartalar ro'yxati uchun umumiy skelet.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.count = 4});
  final int count;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(AmsSpace.s16),
    children: [
      for (var i = 0; i < count; i++) ...[
        const AmsSkeleton(height: 96, radius: 12),
        const SizedBox(height: AmsSpace.s8),
      ],
    ],
  );
}
