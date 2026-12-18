import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/start_session_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/presentation/view/screens/create_class_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Session tab for teachers: opens Start Session for their first class, or
/// prompts them to create a class first.
class TeacherSessionTab extends StatefulWidget {
  const TeacherSessionTab({super.key, required this.teacher});

  final AppUser teacher;

  @override
  State<TeacherSessionTab> createState() => _TeacherSessionTabState();
}

class _TeacherSessionTabState extends State<TeacherSessionTab> {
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

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClassRoom>>(
      stream: _classesStream,
      builder:
          (BuildContext context, AsyncSnapshot<List<ClassRoom>> snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Session')),
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                NetworkErrorCard(
                  title: 'Could not load your classes',
                  onRetry: _retry,
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final classes = snapshot.data!;
        if (classes.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Session')),
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                StateCard(
                  icon: Icons.class_outlined,
                  title: 'Create a class first',
                  message: 'You need a class before you can start an '
                      'attendance session.',
                  actionLabel: 'Create class',
                  onAction: _openCreateClass,
                ),
              ],
            ),
          );
        }
        return StartSessionScreen(
          key: ValueKey<String>(classes.first.id),
          teacher: widget.teacher,
          classRoom: classes.first,
        );
      },
    );
  }
}
