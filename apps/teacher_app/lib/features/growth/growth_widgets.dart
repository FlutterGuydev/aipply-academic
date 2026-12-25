import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:material_ui/material_ui.dart';

/// "Rivojlanish" bo'limining umumiy bo'laklari.

const growthGap = SizedBox(height: AmsSpace.s12);

/// Sarlavhali karta.
class GrowthSection extends StatelessWidget {
  const GrowthSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => AmsCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: context.style(AmsText.h3))),
            ?trailing,
          ],
        ),
        const SizedBox(height: AmsSpace.s12),
        child,
      ],
    ),
  );
}

/// Ikonka va matn: "Muddat: 28.12.2026".
class GrowthIconLine extends StatelessWidget {
  const GrowthIconLine({
    super.key,
    required this.icon,
    required this.text,
    this.color,
  });

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.ams.textSecondary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: fg),
        ),
        const SizedBox(width: AmsSpace.s8),
        Expanded(
          child: Text(text, style: context.style(AmsText.bodySmall, color: fg)),
        ),
      ],
    );
  }
}

/// Tab ichidagi ro'yxat: tortib yangilash bilan.
class GrowthList extends StatelessWidget {
  const GrowthList({
    super.key,
    required this.onRefresh,
    required this.children,
  });

  final Future<void> Function() onRefresh;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AmsSpace.s16,
        AmsSpace.s16,
        AmsSpace.s16,
        AmsSpace.s32,
      ),
      children: children,
    ),
  );
}

/// Pastdan chiqadigan oyna (root navigator — pastki menyu ustida).
Future<T?> showGrowthSheet<T>(
  BuildContext context,
  WidgetBuilder builder,
) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  backgroundColor: context.ams.bgSurface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AmsRadius.sheet)),
  ),
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.9,
    ),
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: builder(context),
    ),
  ),
);

/// Oynaning tarkibi: sarlavha, yopish tugmasi va aylanadigan qism.
class GrowthSheetBody extends StatelessWidget {
  const GrowthSheetBody({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AmsSpace.s20,
              AmsSpace.s16,
              AmsSpace.s8,
              AmsSpace.s4,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.style(AmsText.h3)),
                      if (subtitle case final s?)
                        Text(
                          s,
                          style: context.style(
                            AmsText.bodySmall,
                            color: c.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Yopish',
                  icon: Icon(LucideIcons.x, color: c.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AmsSpace.s20,
                AmsSpace.s8,
                AmsSpace.s20,
                AmsSpace.s20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Oynadagi matnli forma: maydon, xato va yuborish tugmasi. Use case
/// natijasini o'zi ko'rsatadi; muvaffaqiyatda [onDone] chaqiriladi.
class GrowthTextForm<T> extends StatefulWidget {
  const GrowthTextForm({
    super.key,
    required this.fieldKey,
    required this.submitKey,
    required this.field,
    required this.label,
    required this.hint,
    required this.submitLabel,
    required this.submit,
    required this.onDone,
    this.helper,
    this.submitIcon = LucideIcons.send,
  });

  final String fieldKey;
  final String submitKey;

  /// Use case maydon nomi — xato matni shu bo'yicha olinadi.
  final String field;
  final String label;
  final String hint;
  final String? helper;
  final String submitLabel;
  final IconData submitIcon;
  final Future<Result<T>> Function(String text) submit;
  final ValueChanged<T> onDone;

  @override
  State<GrowthTextForm<T>> createState() => _GrowthTextFormState<T>();
}

class _GrowthTextFormState<T> extends State<GrowthTextForm<T>> {
  final _text = TextEditingController();
  bool _busy = false;
  String? _fieldError;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _fieldError = null;
      _error = null;
    });
    final r = await widget.submit(_text.text);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) {
      if (f case InvalidFormFailure(:final fields)) {
        final reason = fields[widget.field];
        setState(
          () => _fieldError = reason == null
              ? f.message
              : fieldErrorText(widget.field, reason),
        );
      } else {
        setState(() => _error = f.message);
      }
    }, widget.onDone);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AmsTextField(
        key: ValueKey(widget.fieldKey),
        label: widget.label,
        hint: widget.hint,
        helper: widget.helper,
        controller: _text,
        minLines: 3,
        maxLines: 6,
        density: AmsDensity.mobile,
        enabled: !_busy,
        error: _fieldError,
        onChanged: (_) {
          if (_fieldError != null) setState(() => _fieldError = null);
        },
      ),
      if (_error case final e?) ...[
        const SizedBox(height: AmsSpace.s12),
        AmsAlert(tone: AmsTone.danger, title: e),
      ],
      const SizedBox(height: AmsSpace.s16),
      AmsButton(
        key: ValueKey(widget.submitKey),
        label: widget.submitLabel,
        icon: widget.submitIcon,
        expand: true,
        density: AmsDensity.mobile,
        loading: _busy,
        onPressed: _busy ? null : _submit,
      ),
    ],
  );
}
