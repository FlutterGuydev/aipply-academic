import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Hali qurilmagan bo'lim uchun vaqtinchalik sahifa.
class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Padding(
      padding: const EdgeInsets.all(AmsSpace.s16),
      child: Align(
        alignment: Alignment.topCenter,
        child: AmsStateView(
          kind: AmsStateKind.locked,
          title: 'Tez orada',
          message: message,
        ),
      ),
    ),
  );
}
