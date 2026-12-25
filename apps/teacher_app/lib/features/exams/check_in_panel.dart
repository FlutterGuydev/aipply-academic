import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

/// Dars oynasidagi "Darsga keldim" belgisi (dars intizomi). Belgi darsdan
/// 30 daqiqa oldin ochiladi; 5 daqiqadan keyin — "kech keldi".
class CheckInPanel extends StatefulWidget {
  const CheckInPanel({super.key, required this.lesson});

  final Lesson lesson;

  @override
  State<CheckInPanel> createState() => _CheckInPanelState();
}

class _CheckInPanelState extends State<CheckInPanel> {
  late final AppUser? _user = context.read<SessionCubit>().user;
  LessonCheckIn? _mark;
  bool _loaded = false;
  bool _busy = false;

  Lesson get _l => widget.lesson;
  bool get _own => _user != null && _l.teacherId == _user.id;

  @override
  void initState() {
    super.initState();
    if (_own && !CheckInPolicy.excluded(_l)) _load();
  }

  Future<void> _load() async {
    final r = await GetIt.I<GetLessonCheckIn>()(_l);
    if (!mounted) return;
    setState(() {
      _mark = r.valueOrNull;
      _loaded = true;
    });
  }

  Future<void> _checkIn() async {
    setState(() => _busy = true);
    final r = await GetIt.I<CheckInToLesson>()(_l, by: _user!);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) => showAmsToast(context, f.message, success: false), (m) {
      setState(() => _mark = m);
      final late = CheckInPolicy.lateMinutes(_l, m.at);
      showAmsToast(
        context,
        late > 0
            ? 'Belgi qo\'yildi: $late daqiqa kechikish'
            : 'Belgi qo\'yildi',
        success: late == 0,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_own || CheckInPolicy.excluded(_l) || !_loaded) {
      return const SizedBox.shrink();
    }
    final now = GetIt.I<Clock>().now();
    final mark = _mark;
    final Widget child;
    if (mark != null) {
      final state = CheckInPolicy.state(_l, mark.at, now);
      final late = CheckInPolicy.lateMinutes(_l, mark.at);
      child = AmsAlert(
        key: const ValueKey('lesson-checkin-done'),
        tone: state.tone,
        title: 'Darsga keldingiz: ${UzFormat.time(mark.at)}',
        body: late > 0 ? '${state.label}, $late daqiqa' : state.label,
      );
    } else if (CheckInPolicy.windowOpen(_l, now)) {
      child = AmsButton(
        key: const ValueKey('lesson-checkin'),
        label: 'Darsga keldim',
        icon: LucideIcons.doorOpen,
        variant: AmsButtonVariant.secondary,
        density: AmsDensity.mobile,
        expand: true,
        loading: _busy,
        onPressed: _busy ? null : _checkIn,
      );
    } else if (now.isBefore(_l.startsAt)) {
      child = Text(
        "Kelganingizni darsdan 30 daqiqa oldin belgilaysiz.",
        style: context.style(AmsText.caption, color: context.ams.textSecondary),
      );
    } else {
      child = const AmsAlert(
        tone: AmsTone.danger,
        title: "Belgi qo'yilmagan",
        body: 'Dars kelmagan deb hisoblanadi.',
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AmsSpace.s12),
      child: child,
    );
  }
}
