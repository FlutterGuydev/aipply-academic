import 'package:app_core/app_core.dart';
import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class LessonWorkState {
  const LessonWorkState({
    this.work,
    this.loadFailure,
    this.draft = const ReportDraft(),
    this.pending = const {},
    this.errors = const {},
    this.busy = false,
    this.draftSaved = false,
    this.syncFailure,
  });

  final LessonWork? work;
  final Failure? loadFailure;

  /// Hisobot qoralamasi (telefonda saqlanadi).
  final ReportDraft draft;

  /// Serverga hali yetmagan tayyorgarlik belgilari: band id → holat.
  final Map<String, bool> pending;

  /// Hisobot formasidagi xatolar: maydon → sabab.
  final Map<String, ValidationReason> errors;

  /// So'rov ketmoqda — tugmalar ikki marta bosilmaydi.
  final bool busy;

  /// Qoralama telefonda saqlandi ("Qoralama saqlandi" belgisi).
  final bool draftSaved;

  /// Oxirgi yuborish/sinxronlash xatosi — qayta urinish tugmasi chiqadi.
  final Failure? syncFailure;

  /// Band belgilanganmi: avval yuborilmagan belgi, keyin server holati.
  bool isDone(String itemId) =>
      pending[itemId] ?? work?.checklist.isDone(itemId) ?? false;

  int get doneCount =>
      work?.checklist.items.where((i) => isDone(i.id)).length ?? 0;

  LessonWorkState copyWith({
    LessonWork? work,
    ReportDraft? draft,
    Map<String, bool>? pending,
    Map<String, ValidationReason>? errors,
    bool? busy,
    bool? draftSaved,
    Failure? syncFailure,
    bool clearSyncFailure = false,
  }) => LessonWorkState(
    work: work ?? this.work,
    draft: draft ?? this.draft,
    pending: pending ?? this.pending,
    errors: errors ?? this.errors,
    busy: busy ?? this.busy,
    draftSaved: draftSaved ?? this.draftSaved,
    syncFailure: clearSyncFailure ? null : syncFailure ?? this.syncFailure,
  );
}

/// Amal natijasi: muvaffaqiyat yoki foydalanuvchiga ko'rsatiladigan xato.
typedef LessonOutcome = ({bool ok, String? message});

/// Bitta dars bo'yicha ustoz ishi (Jarayon 03): tayyorgarlik ro'yxati,
/// davomat va hisobot. Qoralamalar [LessonDraftStore]da saqlanadi —
/// sahifa yopilsa yoki internet uzilsa ham yo'qolmaydi.
class LessonWorkCubit extends Cubit<LessonWorkState> {
  LessonWorkCubit({
    required this.lessonId,
    required this._user,
    required this._get,
    required this._start,
    required this._toggle,
    required this._submit,
    required this._drafts,
  }) : super(const LessonWorkState());

  final String lessonId;
  final AppUser _user;
  final GetLessonWork _get;
  final StartPreparation _start;
  final TogglePreparationItem _toggle;
  final SubmitLessonReport _submit;
  final LessonDraftStore _drafts;

  /// Ma'lumot va qoralamalarni yuklaydi; yuborilmagan belgilar bo'lsa,
  /// ularni serverga qayta yuborishga urinadi.
  Future<void> load() async {
    final r = await _get(lessonId, by: _user);
    final draft = await _drafts.loadReport(lessonId);
    final pending = await _drafts.pendingItems(lessonId);
    if (isClosed) return;
    switch (r) {
      case Err(:final failure):
        emit(LessonWorkState(loadFailure: failure));
      case Ok(:final value):
        final keep = value.canPrepare ? pending : const <String, bool>{};
        if (keep.isEmpty && pending.isNotEmpty) {
          await _drafts.savePendingItems(lessonId, const {});
        }
        emit(
          LessonWorkState(
            work: value,
            draft: draft ?? const ReportDraft(),
            pending: keep,
            draftSaved: draft != null,
          ),
        );
        if (keep.isNotEmpty) await syncPending();
    }
  }

  // ------------------------------------------------------- tayyorgarlik

  Future<LessonOutcome> startPreparation() async {
    if (state.work == null || state.busy) return (ok: false, message: null);
    emit(state.copyWith(busy: true));
    final r = await _start(lessonId, by: _user);
    if (isClosed) return (ok: false, message: null);
    return r.fold(
      (f) {
        emit(state.copyWith(busy: false));
        return (ok: false, message: f.message);
      },
      (w) {
        emit(state.copyWith(work: w, busy: false));
        return (ok: true, message: null);
      },
    );
  }

  /// Bandni belgilaydi. Belgi avval telefonda saqlanadi, keyin serverga
  /// ketadi; internet bo'lmasa qoralamada qoladi.
  Future<LessonOutcome> toggle(String itemId, bool done) async {
    final w = state.work;
    if (w == null || !w.canPrepare) return (ok: false, message: null);
    final pending = {...state.pending, itemId: done};
    await _drafts.savePendingItems(lessonId, pending);
    if (isClosed) return (ok: false, message: null);
    emit(state.copyWith(pending: pending, clearSyncFailure: true));
    return _push(itemId, done);
  }

  /// Yuborilmagan barcha belgilarni qayta yuboradi.
  Future<LessonOutcome> syncPending() async {
    emit(state.copyWith(clearSyncFailure: true));
    var outcome = (ok: true, message: null as String?);
    for (final e in {...state.pending}.entries) {
      outcome = await _push(e.key, e.value);
      if (!outcome.ok || isClosed) break;
    }
    return outcome;
  }

  Future<LessonOutcome> _push(String itemId, bool done) async {
    final r = await _toggle(lessonId, itemId, done: done, by: _user);
    if (isClosed) return (ok: false, message: null);
    switch (r) {
      case Ok(:final value):
        final pending = {...state.pending};
        if (pending[itemId] == done) pending.remove(itemId);
        await _drafts.savePendingItems(lessonId, pending);
        if (isClosed) return (ok: false, message: null);
        emit(state.copyWith(work: value, pending: pending));
        return (ok: true, message: null);
      case Err(:final failure)
          when failure is NetworkFailure || failure is ServerFailure:
        // Belgi telefonda qoladi — keyin qayta yuboriladi.
        emit(state.copyWith(syncFailure: failure));
        return (ok: false, message: null);
      case Err(:final failure):
        // Qayta yuborish foyda bermaydi (ruxsat yo'q, dars holati o'zgargan).
        final pending = {...state.pending}..remove(itemId);
        await _drafts.savePendingItems(lessonId, pending);
        if (isClosed) return (ok: false, message: null);
        emit(state.copyWith(pending: pending));
        return (ok: false, message: failure.message);
    }
  }

  // ------------------------------------------------------------ hisobot

  void toggleAbsent(int index) {
    final absent = {...state.draft.absent};
    if (!absent.remove(index)) absent.add(index);
    _edit(state.draft.copyWith(absent: absent), SubmitLessonReport.noteField);
  }

  void topicChanged(String v) => _edit(
    state.draft.copyWith(coveredTopic: v),
    SubmitLessonReport.topicField,
  );

  void homeworkChanged(String v) => _edit(
    state.draft.copyWith(homework: v),
    SubmitLessonReport.homeworkField,
  );

  void noteChanged(String v) =>
      _edit(state.draft.copyWith(note: v), SubmitLessonReport.noteField);

  void _edit(ReportDraft draft, String field) {
    final errors = {...state.errors}..remove(field);
    emit(state.copyWith(draft: draft, errors: errors, draftSaved: false));
    _save(draft);
  }

  Future<void> _save(ReportDraft draft) async {
    await _drafts.saveReport(lessonId, draft);
    // Kechroq tahrir bo'lgan bo'lsa, eskisi "saqlandi" demasin.
    if (!isClosed && state.draft == draft) {
      emit(state.copyWith(draftSaved: true));
    }
  }

  /// Hisobotni yuboradi. Muvaffaqiyatda qoralama o'chiriladi; xatoda
  /// qoralama saqlanib qoladi va qayta urinish mumkin.
  Future<LessonOutcome> submit() async {
    final w = state.work;
    if (w == null || state.busy) return (ok: false, message: null);
    final draft = state.draft;
    emit(state.copyWith(busy: true, errors: const {}, clearSyncFailure: true));
    await _drafts.saveReport(lessonId, draft);
    final r = await _submit(lessonId, draft, by: _user);
    if (isClosed) return (ok: false, message: null);
    switch (r) {
      case Ok(:final value):
        await _drafts.clearReport(lessonId);
        if (isClosed) return (ok: false, message: null);
        emit(
          LessonWorkState(
            work: value,
            draft: const ReportDraft(),
            pending: state.pending,
          ),
        );
        return (ok: true, message: null);
      case Err(failure: InvalidFormFailure(:final fields)):
        emit(state.copyWith(busy: false, errors: fields, draftSaved: true));
        return (ok: false, message: null);
      case Err(:final failure):
        emit(
          state.copyWith(busy: false, draftSaved: true, syncFailure: failure),
        );
        return (ok: false, message: failure.message);
    }
  }
}
