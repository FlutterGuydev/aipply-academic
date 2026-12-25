import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dars bo'yicha qoralamalar telefonda (internetsiz ham) saqlanadi:
/// hisobot qoralamasi va hali yuborilmagan tayyorgarlik belgilari.
/// Sahifa yopilsa yoki internet uzilsa ham yo'qolmaydi.
abstract interface class LessonDraftStore {
  Future<ReportDraft?> loadReport(String lessonId);
  Future<void> saveReport(String lessonId, ReportDraft draft);
  Future<void> clearReport(String lessonId);

  /// Serverga yetib bormagan tayyorgarlik belgilari: band id → holat.
  Future<Map<String, bool>> pendingItems(String lessonId);
  Future<void> savePendingItems(String lessonId, Map<String, bool> items);
}

/// Xotiradagi qoralamalar — testlar uchun (va saqlash ishlamasa — zaxira).
final class MemoryLessonDraftStore implements LessonDraftStore {
  final _reports = <String, ReportDraft>{};
  final _items = <String, Map<String, bool>>{};

  @override
  Future<ReportDraft?> loadReport(String lessonId) async => _reports[lessonId];

  @override
  Future<void> saveReport(String lessonId, ReportDraft draft) async =>
      _reports[lessonId] = draft;

  @override
  Future<void> clearReport(String lessonId) async => _reports.remove(lessonId);

  @override
  Future<Map<String, bool>> pendingItems(String lessonId) async => {
    ...?_items[lessonId],
  };

  @override
  Future<void> savePendingItems(
    String lessonId,
    Map<String, bool> items,
  ) async {
    if (items.isEmpty) {
      _items.remove(lessonId);
    } else {
      _items[lessonId] = {...items};
    }
  }
}

/// Telefon xotirasi (shared_preferences: Android, iOS, veb — localStorage).
/// Platforma xotirasi ishlamasa, xotiradagi zaxiraga o'tadi.
final class DeviceLessonDraftStore implements LessonDraftStore {
  DeviceLessonDraftStore();

  final _fallback = MemoryLessonDraftStore();
  Future<SharedPreferences?>? _prefs;

  Future<SharedPreferences?> get _instance =>
      _prefs ??= SharedPreferences.getInstance()
          .then<SharedPreferences?>((p) => p)
          .catchError((Object _) => null);

  static String _reportKey(String id) => 'lesson_draft.report.$id';
  static String _itemsKey(String id) => 'lesson_draft.items.$id';

  @override
  Future<ReportDraft?> loadReport(String lessonId) async {
    final p = await _instance;
    if (p == null) return _fallback.loadReport(lessonId);
    final raw = p.getString(_reportKey(lessonId));
    if (raw == null) return null;
    try {
      return ReportDraft.fromJson(
        (jsonDecode(raw) as Map).cast<String, Object?>(),
      );
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveReport(String lessonId, ReportDraft draft) async {
    final p = await _instance;
    if (p == null) return _fallback.saveReport(lessonId, draft);
    await p.setString(_reportKey(lessonId), jsonEncode(draft.toJson()));
  }

  @override
  Future<void> clearReport(String lessonId) async {
    final p = await _instance;
    if (p == null) return _fallback.clearReport(lessonId);
    await p.remove(_reportKey(lessonId));
  }

  @override
  Future<Map<String, bool>> pendingItems(String lessonId) async {
    final p = await _instance;
    if (p == null) return _fallback.pendingItems(lessonId);
    final raw = p.getString(_itemsKey(lessonId));
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map).map(
        (k, v) => MapEntry(k as String, v == true),
      );
    } on FormatException {
      return {};
    }
  }

  @override
  Future<void> savePendingItems(
    String lessonId,
    Map<String, bool> items,
  ) async {
    final p = await _instance;
    if (p == null) return _fallback.savePendingItems(lessonId, items);
    if (items.isEmpty) {
      await p.remove(_itemsKey(lessonId));
    } else {
      await p.setString(_itemsKey(lessonId), jsonEncode(items));
    }
  }
}
