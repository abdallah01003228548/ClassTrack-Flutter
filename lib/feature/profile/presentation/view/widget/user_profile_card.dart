import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/initial_avatar.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:flutter/material.dart';

/// Card showing the signed-in user's account details (name, role, ID/section).
class UserProfileCard extends StatelessWidget {
  const UserProfileCard({super.key, required this.user});

  final AppUser user;

  Widget _profileRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleLabel = user.role == UserRole.teacher ? 'Teacher' : 'Student';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                InitialAvatar(name: user.name, radius: 26, fontSize: 20),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        roleLabel,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            _profileRow(Icons.email_outlined, 'Email', user.email),
            _profileRow(Icons.school_outlined, 'Role', roleLabel),
            if (user.role == UserRole.student) ...<Widget>[
              _profileRow(
                Icons.badge_outlined,
                'Student ID',
                user.studentId ?? 'Not provided',
              ),
              _profileRow(
                Icons.group_outlined,
                'Section',
                user.section ?? 'Not provided',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
