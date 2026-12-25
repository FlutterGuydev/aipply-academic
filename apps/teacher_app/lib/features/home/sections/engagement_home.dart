import 'package:material_ui/material_ui.dart';

import '../../engagement/engagement_home_card.dart';

/// Bosh sahifadagi bo'limlar: tanga va o'rin, ertangi dars eslatmasi,
/// yangi qoidalarni tasdiqlash. Har bir vidjet o'z yuqori oralig'ini o'zi qo'yadi.
List<Widget> engagementHomeSections(BuildContext context) => const [
  EngagementHomeCard(),
];
