import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';
import '../dashboard/lesson_drawer.dart';
import '../groups/groups_page.dart' show groupPath;
import '../teachers/teachers_list_page.dart';

/// Qidiruv natijasi: nima topildi va bosilganda nima ochiladi.
final class SearchHit {
  const SearchHit({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.open,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// [context] — drawer yopilgandan keyingi (sahifa) konteksti.
  final void Function(BuildContext context) open;
}

/// "Ustoz, guruh yoki dars qidirish": bo'limlar, ustozlar va bugungi darslar.
abstract final class GlobalSearch {
  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp('[ʻʼ‘’`\']'), "'").trim();

  static bool _has(String text, String q) =>
      _norm(q).split(RegExp(r'\s+')).every(_norm(text).contains);

  static Future<Map<String, List<SearchHit>>> run(String query) async {
    final q = query.trim();
    final teachers = await GetIt.I<GetTeachers>()();
    final groups = await GetIt.I<GetGroups>()();
    final now = GetIt.I<Clock>().now();
    final lessons = await GetIt.I<LessonRepository>().lessonsOn(now);
    return {
      "Bo'limlar": [
        for (final m in AdminModule.values)
          if (_has('${m.label} ${m.description}', q))
            SearchHit(
              icon: m.icon,
              title: m.label,
              subtitle: m.description,
              open: (c) => c.go(m.path),
            ),
      ],
      'Ustozlar': [
        for (final t in TeacherFilter(
          query: q,
        ).apply(teachers.valueOrNull ?? const []))
          SearchHit(
            icon: LucideIcons.user,
            title: t.fullName,
            subtitle: '${t.level.label} · ${t.status.label}',
            open: (c) => c.go(teacherPath(t.id)),
          ),
      ],
      'Guruhlar': [
        for (final g in groups.valueOrNull?.groups ?? const <AcademicGroup>[])
          if (_has('${g.code} ${g.courseName} ${g.teacherName} ${g.room}', q))
            SearchHit(
              icon: LucideIcons.boxes,
              title: g.code,
              subtitle: '${g.courseName} · ${g.teacherName} · ${g.room}',
              open: (c) => c.go(groupPath(g.id)),
            ),
      ],
      'Bugungi darslar': [
        for (final l in lessons.valueOrNull ?? const <Lesson>[])
          if (_has('${l.groupCode} ${l.topic} ${l.teacherName} ${l.room}', q))
            SearchHit(
              icon: LucideIcons.presentation,
              title: '${l.groupCode}, ${l.lessonNumber}-dars',
              subtitle:
                  '${UzFormat.time(l.startsAt)} · ${l.topic} · ${l.teacherName}',
              open: (c) => showLessonDrawer(c, l, GetIt.I<Clock>().now()),
            ),
      ],
    };
  }
}

Future<void> showGlobalSearch(BuildContext context, String query) async {
  if (query.trim().length < 2) {
    showAmsToast(context, 'Kamida 2 ta harf yozing', success: false);
    return;
  }
  final hit = await showAmsDrawer<SearchHit>(
    context,
    title: 'Qidiruv',
    subtitle: '«${query.trim()}»',
    builder: (context) => FutureBuilder(
      future: GlobalSearch.run(query),
      builder: (context, snap) {
        final groups = snap.data;
        if (groups == null) {
          return const Column(
            children: [
              AmsSkeleton(height: 56),
              SizedBox(height: AmsSpace.s8),
              AmsSkeleton(height: 56),
            ],
          );
        }
        final found = groups.entries.where((e) => e.value.isNotEmpty);
        if (found.isEmpty) {
          return const AmsStateView(
            kind: AmsStateKind.empty,
            title: 'Hech narsa topilmadi',
            message: "Yozilishini tekshiring yoki boshqa so'z bilan qidiring.",
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final e in found) ...[
              Padding(
                padding: const EdgeInsets.only(
                  top: AmsSpace.s8,
                  bottom: AmsSpace.s4,
                ),
                child: Text(
                  '${e.key} · ${e.value.length}',
                  style: context.style(
                    AmsText.caption,
                    color: context.ams.textSecondary,
                  ),
                ),
              ),
              for (final h in e.value.take(8))
                AmsListRow(
                  icon: h.icon,
                  title: h.title,
                  subtitle: h.subtitle,
                  onTap: () => Navigator.of(context).pop(h),
                ),
            ],
          ],
        );
      },
    ),
  );
  if (hit != null && context.mounted) hit.open(context);
}
