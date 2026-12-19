import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/app_primary_button.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/presentation/view/widget/join_code_qr_panel.dart';
import 'package:flutter/material.dart';

/// Form inputs for creating a new class (FR2).
class CreateClassForm extends StatelessWidget {
  const CreateClassForm({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.subjectController,
    required this.isBusy,
    required this.errorMessage,
    required this.onCreate,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController subjectController;
  final bool isBusy;
  final String? errorMessage;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            controller: nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Class name',
              hintText: 'Mobile Programming II',
              prefixIcon: Icon(Icons.class_outlined),
            ),
            validator: (String? value) =>
                (value == null || value.trim().isEmpty)
                    ? 'Enter a class name'
                    : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: subjectController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Semester / section',
              hintText: 'Spring 2026 · Section 3',
              prefixIcon: Icon(Icons.subject_outlined),
            ),
            validator: (String? value) =>
                (value == null || value.trim().isEmpty)
                    ? 'Enter the semester or section'
                    : null,
          ),
          const SizedBox(height: 16),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: <Widget>[
                  Icon(Icons.qr_code_2_outlined, color: AppColors.primary),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'After creating the class, students join with a '
                      '6-character code or by scanning its QR code.',
                      style: TextStyle(color: AppColors.muted, height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (errorMessage != null) ...<Widget>[
            const SizedBox(height: 16),
            Text(errorMessage!, style: const TextStyle(color: AppColors.error)),
          ],
          const SizedBox(height: 20),
          AppPrimaryButton(
            label: 'Create class',
            isLoading: isBusy,
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}

/// Confirmation screen body displaying the created class join code and QR.
class ClassCreatedView extends StatelessWidget {
  const ClassCreatedView({
    super.key,
    required this.classRoom,
    required this.onDone,
  });

  final ClassRoom classRoom;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Icon(
          Icons.check_circle_outline,
          size: 64,
          color: AppColors.success,
        ),
        const SizedBox(height: 16),
        Text(
          '${classRoom.name} is ready',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: JoinCodeQrPanel(joinCode: classRoom.joinCode),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: onDone, child: const Text('Done')),
      ],
    );
  }
}
