import '../../../core/widgets/auth_logo.dart';

import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import '../../../core/theme/app_theme.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() {
    if (!_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    context.read<AuthBloc>().add(AuthLoginRequested(_emailController.text.trim(), _passwordController.text));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final loading = auth.status == AuthStatus.loading;
    return VoyoScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.screenMargin),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AuthLogo(),
                  const SizedBox(height: AppSpacing.xl),
                  const Text('UTS SmartRoom', textAlign: TextAlign.center, style: AppTextStyles.label),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'A space for your next idea.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.editorial,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Find and book a room in a few taps',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextFormField(
                    controller: _emailController,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(AppIcons.email)),
                    validator: (value) {
                      if (value == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
                        return 'Enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    controller: _passwordController,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: loading ? null : (_) => _login(),
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(AppIcons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? AppIcons.hidden : AppIcons.visible),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Enter your password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (auth.status == AuthStatus.failure)
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSurface,
                        borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                      ),
                      child: const Text('Login failed. Check your email and password.', style: AppTextStyles.error),
                    ),
                  const SizedBox(height: AppSpacing.xl),
                  VoyoAction(
                    onPressed: loading ? null : _login,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(loading ? 'Logging in...' : 'Log in'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextButton(
                    onPressed: loading
                        ? null
                        : () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));
                          },
                    child: const Text("New here? Create an account"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
