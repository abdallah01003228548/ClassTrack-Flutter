import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:flutter/material.dart';

/// Form inputs for login and role-based sign-up (FR1).
class AuthFormFields extends StatelessWidget {
  const AuthFormFields({
    super.key,
    required this.formKey,
    required this.isSignUp,
    required this.role,
    required this.obscurePassword,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.studentIdController,
    required this.sectionController,
    required this.onRoleChanged,
    required this.onTogglePasswordVisibility,
  });

  final GlobalKey<FormState> formKey;
  final bool isSignUp;
  final UserRole role;
  final bool obscurePassword;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController studentIdController;
  final TextEditingController sectionController;
  final ValueChanged<UserRole> onRoleChanged;
  final VoidCallback onTogglePasswordVisibility;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (isSignUp) ...<Widget>[
            TextFormField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (String? value) =>
                  (value == null || value.trim().isEmpty)
                      ? 'Enter your full name'
                      : null,
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'I am a',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<UserRole>(
              key: const Key('roleSelector'),
              segments: const <ButtonSegment<UserRole>>[
                ButtonSegment<UserRole>(
                  value: UserRole.teacher,
                  label: Text('Teacher'),
                  icon: Icon(Icons.school_outlined),
                ),
                ButtonSegment<UserRole>(
                  value: UserRole.student,
                  label: Text('Student'),
                  icon: Icon(Icons.person_outline),
                ),
              ],
              selected: <UserRole>{role},
              onSelectionChanged: (Set<UserRole> selection) =>
                  onRoleChanged(selection.first),
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            key: const Key('emailField'),
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const <String>[AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email address',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (String? value) {
              final email = value?.trim() ?? '';
              if (email.isEmpty || !email.contains('@')) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('passwordField'),
            controller: passwordController,
            obscureText: obscurePassword,
            autofillHints: const <String>[AutofillHints.password],
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                tooltip: obscurePassword ? 'Show password' : 'Hide password',
                onPressed: onTogglePasswordVisibility,
              ),
            ),
            validator: (String? value) => (value == null || value.length < 6)
                ? 'Password must be at least 6 characters'
                : null,
          ),
          if (isSignUp && role == UserRole.student) ...<Widget>[
            const SizedBox(height: 16),
            TextFormField(
              controller: studentIdController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Student ID',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (String? value) =>
                  (value == null || value.trim().isEmpty)
                      ? 'Enter your student ID'
                      : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: sectionController,
              decoration: const InputDecoration(
                labelText: 'Section',
                prefixIcon: Icon(Icons.group_outlined),
              ),
              validator: (String? value) =>
                  (value == null || value.trim().isEmpty)
                      ? 'Enter your section'
                      : null,
            ),
          ],
        ],
      ),
    );
  }
}
