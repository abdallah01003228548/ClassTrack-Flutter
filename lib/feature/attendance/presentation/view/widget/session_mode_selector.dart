import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:flutter/material.dart';

/// Two-card selector between Mode 1 (Punch-In) and Mode 2 (Quiz).
class SessionModeSelector extends StatelessWidget {
  const SessionModeSelector({
    super.key,
    required this.selectedMode,
    required this.onModeSelected,
  });

  final SessionMode selectedMode;
  final ValueChanged<SessionMode> onModeSelected;

  Widget _modeCard({
    required BuildContext context,
    required SessionMode mode,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final selected = selectedMode == mode;
    return Expanded(
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? AppColors.softBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onModeSelected(mode),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  icon,
                  color: selected ? AppColors.primary : AppColors.muted,
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _modeCard(
          context: context,
          mode: SessionMode.punchIn,
          title: 'Mode 1',
          description: 'Location punch-in',
          icon: Icons.location_on_outlined,
        ),
        const SizedBox(width: 12),
        _modeCard(
          context: context,
          mode: SessionMode.quiz,
          title: 'Mode 2',
          description: 'Location quiz',
          icon: Icons.quiz_outlined,
        ),
      ],
    );
  }
}
