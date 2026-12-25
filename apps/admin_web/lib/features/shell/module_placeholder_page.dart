import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/admin_modules.dart';

/// Hali qurilmagan modul.
class ModulePlaceholderPage extends StatelessWidget {
  const ModulePlaceholderPage({
    super.key,
    required this.module,
    this.title,
    this.description,
  });

  final AdminModule module;
  final String? title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return ListView(
      padding: const EdgeInsets.all(AmsSpace.s24),
      children: [
        Text(title ?? module.label, style: context.style(AmsText.h1)),
        Text(
          description ?? module.description,
          style: context.style(AmsText.bodySmall, color: c.textSecondary),
        ),
        const SizedBox(height: AmsSpace.s24),
        AmsStateView(
          kind: AmsStateKind.locked,
          title: 'Tez orada',
          message:
              "Bu modul keyingi bosqichlarda quriladi. "
              "Ekranlar tavsifi: docs/admin-web-screens.md.",
        ),
      ],
    );
  }
}
