import '../../../core/widgets/auth_logo.dart';

import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import '../../../core/theme/app_theme.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _idController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String _role = 'Student';
  bool _obscurePassword = true;

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _register() {
    if (!_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    context.read<AuthBloc>().add(
      AuthRegisterRequested(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        fullName: _nameController.text.trim(),
        studentStaffId: _idController.text.trim(),
        role: _role.toLowerCase(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthBloc>().state.status == AuthStatus.loading;
    return VoyoScaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(AppSpacing.screenMargin),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthLogo(),
              const SizedBox(height: AppSpacing.xl),
              const Text('Your campus, connected.', textAlign: TextAlign.center, style: AppTextStyles.editorial),
              const SizedBox(height: AppSpacing.sm),
              const Text('Create your SmartRoom account.', textAlign: TextAlign.center, style: AppTextStyles.bodyMuted),
              const SizedBox(height: 32),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(AppIcons.profile)),
                validator: (value) => value == null || value.trim().isEmpty ? 'Enter your full name' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _idController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: _role == 'Lecturer' ? 'Staff ID' : 'Student ID',
                  prefixIcon: const Icon(AppIcons.badge),
                ),
                validator: (value) => value == null || value.trim().isEmpty ? 'Enter your student / staff ID' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _emailController,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'UTS Email Address', prefixIcon: Icon(AppIcons.email)),
                validator: (value) => value == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())
                    ? 'Enter a valid email'
                    : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _passwordController,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: loading ? null : (_) => _register(),
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  helperText: 'At least 6 characters',
                  prefixIcon: const Icon(AppIcons.lock),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(_obscurePassword ? AppIcons.hidden : AppIcons.visible),
                  ),
                ),
                validator: (value) =>
                    value == null || value.length < 6 ? 'Password must have at least 6 characters' : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Student', label: Text('Student')),
                  ButtonSegment(value: 'Lecturer', label: Text('Lecturer')),
                ],
                selected: {_role},
                onSelectionChanged: loading ? null : (roles) => setState(() => _role = roles.first),
              ),
              const SizedBox(height: AppSpacing.xl),
              VoyoAction(
                onPressed: loading ? null : _register,
                child: Text(loading ? 'Creating account...' : 'Create account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
