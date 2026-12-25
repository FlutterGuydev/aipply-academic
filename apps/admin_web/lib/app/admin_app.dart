import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';

class AdminApp extends StatefulWidget {
  const AdminApp({super.key});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  final _session = GetIt.I<SessionCubit>();
  late final _router = buildAdminRouter(_session);

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _session,
    child: MaterialApp.router(
      title: 'Aipply Academy — Akademik boshqaruv',
      debugShowCheckedModeBanner: false,
      theme: AmsTheme.light(),
      darkTheme: AmsTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: _router,
    ),
  );
}
