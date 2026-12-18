import 'dart:math' as math;

import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/presentation/view/widget/join_code_qr_panel.dart';
import 'package:flutter/material.dart';

/// Header card on Start Session showing class info and a QR dialog button.
class SessionClassHeaderCard extends StatelessWidget {
  const SessionClassHeaderCard({super.key, required this.classRoom});

  final ClassRoom classRoom;

  @override
  Widget build(BuildContext context) {
    final studentCount = math.max(0, classRoom.memberIds.length - 1);
    return SessionInfoCard(
      title: classRoom.name,
      subtitle: '${classRoom.subject} · $studentCount enrolled students',
      trailing: IconButton(
        tooltip: 'Show join QR and code',
        onPressed: () => showJoinCodeQrDialog(context, classRoom),
        icon: const Icon(Icons.qr_code_2, color: AppColors.primary),
      ),
    );
  }
}

/// Card showing the saved Mode 2 quiz template status and Quiz Builder action.
class QuizTemplateStatusCard extends StatelessWidget {
  const QuizTemplateStatusCard({
    super.key,
    required this.isLoading,
    required this.savedCount,
    required this.onOpenQuizBuilder,
  });

  final bool isLoading;
  final int savedCount;
  final VoidCallback onOpenQuizBuilder;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Quiz questions',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Chip(
                    label: Text('$savedCount of 5 saved'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              savedCount == 5
                  ? 'Your saved 5-question quiz will be used for this session.'
                  : 'Write and save 5 questions in the Quiz Builder before '
                      'starting a Mode 2 session.',
              style: const TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onOpenQuizBuilder,
              icon: const Icon(Icons.edit_note_outlined),
              label: const Text('Open Quiz Builder'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slider section for selecting the allowed attendance radius (10–100 m).
class SessionRadiusSelector extends StatelessWidget {
  const SessionRadiusSelector({
    super.key,
    required this.radiusMeters,
    required this.onChanged,
  });

  final double radiusMeters;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Allowed radius',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
            ),
            Chip(label: Text('${radiusMeters.round()} m')),
          ],
        ),
        Slider(
          value: radiusMeters,
          min: 10,
          max: 100,
          divisions: 18,
          label: '${radiusMeters.round()} m',
          onChanged: onChanged,
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text('10 m', style: TextStyle(color: AppColors.muted)),
            Text('100 m', style: TextStyle(color: AppColors.muted)),
          ],
        ),
      ],
    );
  }
}

/// Compact summary row used for Teacher GPS and 2-minute duration details.
class SessionInfoCard extends StatelessWidget {
  const SessionInfoCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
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
                    subtitle,
                    style: const TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// Static GPS and 2-minute window info cards shown on Start Session.
class SessionRulesOverviewCards extends StatelessWidget {
  const SessionRulesOverviewCards({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: <Widget>[
        SessionInfoCard(
          title: 'Teacher location',
          subtitle: 'Your GPS location is captured when you start and '
              'becomes the centre of the allowed area.',
          trailing: Chip(
            avatar: Icon(Icons.gps_fixed, size: 18),
            label: Text('On start'),
            visualDensity: VisualDensity.compact,
          ),
        ),
        SizedBox(height: 16),
        SessionInfoCard(
          title: 'Session duration',
          subtitle: 'Automatically closes after 2 minutes.',
          trailing: Text(
            '2:00',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}
