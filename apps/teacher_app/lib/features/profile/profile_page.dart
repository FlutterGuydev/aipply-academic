import 'package:app_core/app_core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'sections/career_profile.dart';
import 'sections/exams_profile.dart';
import 'sections/content_profile.dart';
import 'sections/engagement_profile.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.read<SessionCubit>();
    final user = session.user!;
    final c = context.ams;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(AmsSpace.s16),
        children: [
          AmsCard(
            child: Row(
              children: [
                AmsAvatar(user.initials, size: 64),
                const SizedBox(width: AmsSpace.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.fullName, style: context.style(AmsText.h3)),
                      Text(
                        [user.positionLabel, ?user.direction].join(', '),
                        style: context.style(
                          AmsText.bodySmall,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AmsSpace.s12),
          AmsCard(
            padding: const EdgeInsets.all(AmsSpace.s4),
            child: Column(
              children: [
                AmsListRow(
                  icon: LucideIcons.phone,
                  title: 'Telefon raqami',
                  subtitle: user.phone.formatted,
                ),
                if (user.level case final level?)
                  AmsListRow(
                    icon: LucideIcons.award,
                    title: 'Daraja',
                    subtitle: '${level.rank}-etap, ${level.label}',
                    // "Rivojlanish" tabi: daraja yo'li va ariza holati.
                    onTap: () =>
                        StatefulNavigationShell.maybeOf(context)?.goBranch(3),
                  ),
                ...careerProfileRows(context),
                ...examsProfileRows(context),
                ...contentProfileRows(context),
                ...engagementProfileRows(context),
              ],
            ),
          ),
          const SizedBox(height: AmsSpace.s24),
          AmsButton(
            label: 'Chiqish',
            icon: LucideIcons.logOut,
            variant: AmsButtonVariant.danger,
            density: AmsDensity.mobile,
            expand: true,
            onPressed: session.signOut,
          ),
        ],
      ),
    );
  }
}
