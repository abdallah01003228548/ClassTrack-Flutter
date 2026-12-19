import 'package:classtrack/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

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
