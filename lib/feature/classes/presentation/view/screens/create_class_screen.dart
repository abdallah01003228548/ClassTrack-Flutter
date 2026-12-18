import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/presentation/view/widget/create_class_views.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Create a class, then display its join code and QR code (FR2).
class CreateClassScreen extends StatefulWidget {
  const CreateClassScreen({super.key, required this.teacher});

  final AppUser teacher;

  @override
  State<CreateClassScreen> createState() => _CreateClassScreenState();
}

class _CreateClassScreenState extends State<CreateClassScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();

  ClassRoom? _createdClass;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  Future<void> _createClass() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final viewModel = context.read<TeacherViewModel>();
    final created = await viewModel.createClass(
      teacher: widget.teacher,
      name: _nameController.text.trim(),
      subject: _subjectController.text.trim(),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _createdClass = created;
      _error = created == null ? viewModel.error : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<TeacherViewModel>().isBusy;
    final created = _createdClass;
    return Scaffold(
      appBar: AppBar(title: const Text('Create class')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          if (created == null)
            CreateClassForm(
              formKey: _formKey,
              nameController: _nameController,
              subjectController: _subjectController,
              isBusy: isBusy,
              errorMessage: _error,
              onCreate: _createClass,
            )
          else
            ClassCreatedView(
              classRoom: created,
              onDone: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}
