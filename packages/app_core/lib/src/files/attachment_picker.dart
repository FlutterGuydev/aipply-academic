import 'package:domain/domain.dart';
import 'package:file_picker/file_picker.dart';

/// Qurilmadan fayl tanlash. Taqdimot qatlami faqat shu abstraksiyani biladi;
/// testlarda soxta implementatsiya beriladi (DIP).
abstract interface class AttachmentPicker {
  /// Tanlangan fayllar; foydalanuvchi bekor qilsa — bo'sh ro'yxat.
  Future<List<TaskFile>> pick();
}

/// Tizim fayl oynasi (iOS, Android, veb).
///
/// Hozircha faqat nom va hajm olinadi. Fayl baytlarini saqlash xizmatiga
/// (Firebase Storage) yuklash backend ulanganda qo'shiladi.
final class SystemAttachmentPicker implements AttachmentPicker {
  const SystemAttachmentPicker();

  @override
  Future<List<TaskFile>> pick() async {
    final files = await FilePicker.pickFiles(dialogTitle: 'Fayl biriktirish');
    return [
      for (final f in files)
        TaskFile(f.name, (((await f.length()) ?? 0) / 1024).ceil()),
    ];
  }
}
