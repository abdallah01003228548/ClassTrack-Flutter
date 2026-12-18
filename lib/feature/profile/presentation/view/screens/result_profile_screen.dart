import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/auth/presentation/view_model/auth_view_model.dart';
import 'package:classtrack/feature/profile/presentation/view/widget/attendance_result_banner.dart';
import 'package:classtrack/feature/profile/presentation/view/widget/user_profile_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Displays an attendance submission result (when provided) and the user's
/// stored profile details with a sign-out action.
class ResultProfileScreen extends StatelessWidget {
  const ResultProfileScreen({
    super.key,
    required this.user,
    this.record,
    this.quizScore,
  });

  final AppUser user;
  final AttendanceRecord? record;
  final int? quizScore;

  Future<void> _signOut(BuildContext context) async {
    await context.read<AuthViewModel>().signOut();
    if (!context.mounted) {
      return;
    }
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final currentRecord = record;
    return Scaffold(
      appBar: AppBar(title: Text(currentRecord == null ? 'Profile' : 'Result')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          if (currentRecord != null) ...<Widget>[
            AttendanceResultBanner(record: currentRecord, quizScore: quizScore),
            const SizedBox(height: 20),
          ],
          const Text(
            'Profile',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 12),
          UserProfileCard(user: user),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout_outlined),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
