import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// To'liq ekranli sahifa: orqaga tugmasi bilan sarlavha.
class EngagementScaffold extends StatelessWidget {
  const EngagementScaffold({
    super.key,
    required this.title,
    required this.body,
  });

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      leading: IconButton(
        tooltip: 'Orqaga',
        icon: const Icon(LucideIcons.arrowLeft),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      shape: Border(bottom: BorderSide(color: context.ams.borderDefault)),
    ),
    body: body,
  );
}

/// Ma'lumotni yuklaydi: skelet → kontent yoki xato ("Qayta urinish").
/// [builder] ga `reload` beriladi — amaldan keyin jim yangilash uchun.
class EngagementLoader<T> extends StatefulWidget {
  const EngagementLoader({
    super.key,
    required this.load,
    required this.builder,
    this.skeletonHeight = 200,
    this.quietErrors = false,
  });

  final Future<Result<T>> Function() load;
  final Widget Function(BuildContext context, T value, VoidCallback reload)
  builder;
  final double skeletonHeight;

  /// Bosh sahifa bo'limlarida xato bo'lsa — hech narsa ko'rsatilmaydi.
  final bool quietErrors;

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
      (f) => widget.quietErrors
          ? const SizedBox.shrink()
          : AmsStateView(
              kind: f is NetworkFailure
                  ? AmsStateKind.offline
                  : AmsStateKind.error,
              title: "Ma'lumot yuklanmadi",
              message: f.message,
              actionLabel: 'Qayta urinish',
              onAction: _load,
            ),
      (v) => widget.builder(context, v, () => _load(silent: true)),
    );
  }
}

/// Katta raqam va izoh (tanga, o'rin, baho).
class EngagementStat extends StatelessWidget {
  const EngagementStat({
    super.key,
    required this.value,
    required this.label,
    this.valueKey,
  });

  final String value;
  final String label;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(value, key: valueKey, style: context.style(AmsText.h2)),
      Text(
        label,
        textAlign: TextAlign.center,
        style: context.style(AmsText.caption, color: context.ams.textSecondary),
      ),
    ],
  );
}
