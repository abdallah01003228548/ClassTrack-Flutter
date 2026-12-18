import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/app_page_header.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:flutter/material.dart';

/// Reference cards for the clear error and empty states shown to students (NFR3).
class StatesScreen extends StatelessWidget {
  const StatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Session')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const <Widget>[
          AppPageHeader(
            title: 'Clear states',
            subtitle: 'When there is no active session, these are the messages '
                'ClassTrack shows instead of a blank screen.',
          ),
          SizedBox(height: 20),
          StateCard(
            icon: Icons.location_on_outlined,
            title: 'Location permission needed',
            message: 'Allow location to verify your attendance.',
          ),
          SizedBox(height: 16),
          StateCard(
            icon: Icons.location_off_outlined,
            title: 'Location is off',
            message: 'Turn on GPS in your phone settings, then try again.',
            color: AppColors.warning,
          ),
          SizedBox(height: 16),
          StateCard(
            icon: Icons.wrong_location_outlined,
            title: 'Outside allowed area',
            message:
                'You are farther from the teacher than the allowed radius. '
                'Move inside the classroom area and try again.',
            color: AppColors.error,
          ),
          SizedBox(height: 16),
          StateCard(
            icon: Icons.timer_off_outlined,
            title: 'Session expired',
            message: 'The 2-minute session has closed. Ask your teacher '
                'to start a new one.',
            color: AppColors.warning,
          ),
          SizedBox(height: 16),
          StateCard(
            icon: Icons.wifi_off_outlined,
            title: 'No internet',
            message: 'Check your connection and retry. Attendance needs '
                'an internet connection to reach your teacher.',
            color: AppColors.error,
          ),
          SizedBox(height: 16),
          StateCard(
            icon: Icons.how_to_reg_outlined,
            title: 'Already recorded',
            message: 'Your attendance for this session is already saved. '
                'You do not need to punch in again.',
            color: AppColors.success,
          ),
        ],
      ),
    );
  }
}
