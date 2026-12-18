import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/app_page_header.dart';
import 'package:classtrack/core/widget/app_primary_button.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/auth/presentation/view/widget/auth_form_fields.dart';
import 'package:classtrack/feature/auth/presentation/view/widget/auth_header.dart';
import 'package:classtrack/feature/auth/presentation/view_model/auth_view_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Login and sign-up screen (FR1).
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _sectionController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  UserRole _role = UserRole.student;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _studentIdController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final viewModel = context.read<AuthViewModel>();
    if (_isSignUp) {
      await viewModel.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        role: _role,
        studentId:
            _role == UserRole.student ? _studentIdController.text.trim() : null,
        section:
            _role == UserRole.student ? _sectionController.text.trim() : null,
      );
      return;
    }
    await viewModel.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AuthViewModel>();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            const SizedBox(height: 28),
            const AuthBrandHeader(),
            const SizedBox(height: 36),
            AppPageHeader(
              title: _isSignUp ? 'Create your account' : 'Welcome back',
              subtitle: _isSignUp
                  ? 'Sign up to join or create classes.'
                  : 'Sign in to continue to your classes.',
            ),
            const SizedBox(height: 24),
            SegmentedButton<bool>(
              segments: const <ButtonSegment<bool>>[
                ButtonSegment<bool>(value: false, label: Text('Login')),
                ButtonSegment<bool>(value: true, label: Text('Sign up')),
              ],
              selected: <bool>{_isSignUp},
              onSelectionChanged: (Set<bool> selection) {
                setState(() => _isSignUp = selection.first);
              },
            ),
            const SizedBox(height: 20),
            AuthFormFields(
              formKey: _formKey,
              isSignUp: _isSignUp,
              role: _role,
              obscurePassword: _obscurePassword,
              nameController: _nameController,
              emailController: _emailController,
              passwordController: _passwordController,
              studentIdController: _studentIdController,
              sectionController: _sectionController,
              onRoleChanged: (UserRole value) => setState(() => _role = value),
              onTogglePasswordVisibility: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
            if (viewModel.error != null) ...<Widget>[
              const SizedBox(height: 16),
              AuthErrorBanner(message: viewModel.error!),
            ],
            const SizedBox(height: 20),
            AppPrimaryButton(
              buttonKey: const Key('continueButton'),
              label: 'Continue',
              isLoading: viewModel.isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: 18),
            const Text(
              'Secure sign-in with Firebase Authentication',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
