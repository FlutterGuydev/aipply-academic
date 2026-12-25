import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../comms_common/comms_widgets.dart';

class _Form extends ChangeNotifier {
  bool busy = false;
  Map<String, ValidationReason> errors = const {};
  String? failure;

  String? errorOf(String field) {
    final r = errors[field];
    return r == null ? null : fieldErrorText(field, r);
  }

  Future<bool> submit(Future<Result<AcademySettings>> Function() run) async {
    if (busy) return false;
    busy = true;
    failure = null;
    notifyListeners();
    final r = await run();
    busy = false;
    errors = const {};
    switch (r) {
      case Ok():
        notifyListeners();
        return true;
      case Err(failure: InvalidFormFailure(:final fields)):
        errors = fields;
      case Err(failure: ValidationFailure(:final field, :final reason)):
        errors = {field: reason};
      case Err(:final failure):
        this.failure = failure.message;
    }
    notifyListeners();
    return false;
  }
}

/// "Filial qo'shish". Saqlansa — true.
Future<bool> showBranchModal(BuildContext context) async {
  final user = context.read<SessionCubit>().user!;
  final form = _Form();
  final name = TextEditingController();
  final ok = await showAmsModal<bool>(
    context,
    title: "Filial qo'shish",
    subtitle: "Yangi filial ro'yxatda darhol paydo bo'ladi",
    width: 480,
    barrierDismissible: false,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmsTextField(
            key: const ValueKey('branch-name'),
            label: 'Filial nomi',
            controller: name,
            hint: 'Masalan: 4-filial',
            error: form.errorOf(AddBranch.nameField),
          ),
          if (form.failure != null) ...[
            const SizedBox(height: AmsSpace.s16),
            AmsAlert(tone: AmsTone.danger, title: form.failure!),
          ],
        ],
      ),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => ModalActions(
        label: 'Saqlash',
        busy: form.busy,
        saveKey: const ValueKey('branch-save'),
        onPressed: () async {
          final ok = await form.submit(
            () => GetIt.I<AddBranch>()(name.text, by: user),
          );
          if (ok && context.mounted) Navigator.of(context).pop(true);
        },
      ),
    ),
  );
  return ok ?? false;
}

/// Xona qo'shish yoki tahrirlash ([room] berilsa). Saqlansa — true.
Future<bool> showRoomModal(
  BuildContext context,
  BranchSetup branch, [
  Room? room,
]) async {
  final user = context.read<SessionCubit>().user!;
  final form = _Form();
  final name = TextEditingController(text: room?.name ?? '');
  final capacity = TextEditingController(
    text: room == null ? '' : '${room.capacity}',
  );
  final ok = await showAmsModal<bool>(
    context,
    title: room == null ? "Xona qo'shish" : 'Xonani tahrirlash',
    subtitle: branch.name,
    width: 480,
    barrierDismissible: false,
    builder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          fieldPair(
            AmsTextField(
              key: const ValueKey('room-name'),
              label: 'Xona',
              controller: name,
              hint: '206-xona',
              error: form.errorOf(SaveRoom.nameField),
            ),
            AmsTextField(
              key: const ValueKey('room-capacity'),
              label: "O'rinlar soni",
              controller: capacity,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              error: form.errorOf(SaveRoom.capacityField),
            ),
          ),
          if (form.failure != null) ...[
            const SizedBox(height: AmsSpace.s16),
            AmsAlert(tone: AmsTone.danger, title: form.failure!),
          ],
        ],
      ),
    ),
    footerBuilder: (context) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => ModalActions(
        label: 'Saqlash',
        busy: form.busy,
        saveKey: const ValueKey('room-save'),
        onPressed: () async {
          final ok = await form.submit(
            () => GetIt.I<SaveRoom>()(
              branch.id,
              roomId: room?.id,
              name: name.text,
              capacity: int.tryParse(capacity.text.trim()),
              by: user,
            ),
          );
          if (ok && context.mounted) Navigator.of(context).pop(true);
        },
      ),
    ),
  );
  return ok ?? false;
}
