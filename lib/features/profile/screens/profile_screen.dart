import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../authentication/bloc/auth_bloc.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final profile = auth.profile;
    final name = profile?.fullName.trim() ?? '';
    final initials = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first)
        .join()
        .toUpperCase();
    final busy = auth.status == AuthStatus.loading;
    return VoyoScaffold(
      appBar: AppBar(
        title: const Text('Profile', style: AppTextStyles.editorialHeading),
        toolbarHeight: (MediaQuery.textScalerOf(context).scale(28) * 1.15 + 24).clamp(64, double.infinity),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenMargin),
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.primaryContainer,
                  child: Text(initials, style: AppTextStyles.title.copyWith(color: AppColors.primary)),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(name, textAlign: TextAlign.center, style: AppTextStyles.editorialHeading),
                const SizedBox(height: AppSpacing.xs),
                Text(profile?.role == 'lecturer' ? 'Lecturer' : 'Student', style: AppTextStyles.bodyMuted),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const Text('University details', style: AppTextStyles.cardTitle),
          const SizedBox(height: AppSpacing.md),
          Column(
            children: [
              ListTile(
                leading: const Icon(AppIcons.badge),
                title: Text(profile?.role == 'lecturer' ? 'Staff ID' : 'Student ID'),
                subtitle: Text(profile?.studentStaffId ?? ''),
              ),
              ListTile(
                leading: const Icon(AppIcons.email),
                title: const Text('Email'),
                subtitle: Text(profile?.email ?? ''),
                trailing: const Icon(AppIcons.lock),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          VoyoAction(
            onPressed: busy
                ? null
                : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
            child: const Text('Edit profile'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton.icon(
            icon: const Icon(AppIcons.logout, size: 18),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: busy
                ? null
                : () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialog) => AlertDialog(
                        title: const Text('Log out?'),
                        content: const Text("You'll need to log in again to book rooms."),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Stay')),
                          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Log out')),
                        ],
                      ),
                    );
                    if (confirmed == true && context.mounted) context.read<AuthBloc>().add(const AuthLogoutRequested());
                  },
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
