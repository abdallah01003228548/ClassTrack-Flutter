import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/initial_avatar.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:flutter/material.dart';

/// Card showing one class in a teacher or student list.
class ClassCard extends StatelessWidget {
  const ClassCard({
    super.key,
    required this.classRoom,
    this.trailing,
    this.onTap,
    this.subtitle,
  });

  final ClassRoom classRoom;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: <Widget>[
              InitialAvatar(name: classRoom.name, fallback: 'C'),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      classRoom.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle ??
                          '${classRoom.subject} · ${classRoom.teacherName}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              trailing ??
                  (onTap == null
                      ? const SizedBox.shrink()
                      : const Icon(
                          Icons.chevron_right,
                          color: AppColors.muted,
                        )),
            ],
          ),
        ),
      ),
    );
  }
}
