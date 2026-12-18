import 'dart:math' as math;

import 'package:classtrack/core/widget/app_page_header.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/start_session_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/presentation/view/screens/create_class_screen.dart';
import 'package:classtrack/feature/classes/presentation/view/widget/class_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Teacher's class list (FR2). Tapping a class opens Start Session.
class TeacherClassesScreen extends StatefulWidget {
  const TeacherClassesScreen({super.key, required this.teacher});

  final AppUser teacher;

  @override
  State<TeacherClassesScreen> createState() => _TeacherClassesScreenState();
}

class _TeacherClassesScreenState extends State<TeacherClassesScreen> {
  late Stream<List<ClassRoom>> _classesStream;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  void _loadClasses() {
    _classesStream = context.read<TeacherViewModel>().classesFor(
          widget.teacher.uid,
        );
  }

  void _retry() => setState(_loadClasses);

  Future<void> _openCreateClass() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            CreateClassScreen(teacher: widget.teacher),
      ),
    );
  }

  Future<void> _openStartSession(ClassRoom classRoom) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            StartSessionScreen(teacher: widget.teacher, classRoom: classRoom),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ClassTrack')),
      body: StreamBuilder<List<ClassRoom>>(
        stream: _classesStream,
        builder:
            (BuildContext context, AsyncSnapshot<List<ClassRoom>> snapshot) {
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                NetworkErrorCard(
                  title: 'Could not load your classes',
                  onRetry: _retry,
                ),
              ],
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final classes = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              const AppPageHeader(
                title: 'My classes',
                subtitle: 'Choose a class or create a new one.',
              ),
              const SizedBox(height: 20),
              if (classes.isEmpty)
                StateCard(
                  icon: Icons.class_outlined,
                  title: 'No classes yet',
                  message: 'Create your first class to get a join code and QR '
                      'code for your students.',
                  actionLabel: 'Create class',
                  onAction: _openCreateClass,
                )
              else
                for (final classRoom in classes) ...<Widget>[
                  ClassCard(
                    classRoom: classRoom,
                    subtitle:
                        '${classRoom.subject} · Join code ${classRoom.joinCode}',
                    trailing: Chip(
                      label: Text(
                        '${math.max(0, classRoom.memberIds.length - 1)} '
                        'students',
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    onTap: () => _openStartSession(classRoom),
                  ),
                  const SizedBox(height: 16),
                ],
              const SizedBox(height: 4),
              FilledButton.icon(
                onPressed: _openCreateClass,
                icon: const Icon(Icons.add),
                label: const Text('Create class'),
              ),
            ],
          );
        },
      ),
    );
  }
}
