import 'package:equatable/equatable.dart';

/// Biriktirilgan fayl: vazifa materiali, ustoz natijasi yoki onbording
/// topshirig'i. Faylning o'zi saqlash xizmatida, bu yerda faqat tavsifi.
final class TaskFile extends Equatable {
  const TaskFile(this.name, this.sizeKb);

  final String name;
  final int sizeKb;

  /// Bitta fayl hajmi chegarasi — 20 MB.
  static const maxSizeKb = 20 * 1024;

  bool get tooLarge => sizeKb > maxSizeKb;

  @override
  List<Object?> get props => [name, sizeKb];
}
