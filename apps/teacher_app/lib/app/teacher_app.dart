import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';

class TeacherApp extends StatefulWidget {
  const TeacherApp({super.key});

  @override
  State<TeacherApp> createState() => _TeacherAppState();
}

class _TeacherAppState extends State<TeacherApp> {
  final _session = GetIt.I<SessionCubit>();
  late final _router = buildTeacherRouter(_session);

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _session,
    child: MaterialApp.router(
      title: 'Aipply Academy — Ustoz',
      debugShowCheckedModeBanner: false,
      theme: AmsTheme.night(),
      themeMode: ThemeMode.light,
      routerConfig: _router,
      builder: (context, child) =>
          AmsBackdrop(child: child ?? const SizedBox.shrink()),
    ),
  );
}
