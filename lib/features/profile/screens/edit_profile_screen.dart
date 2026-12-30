import 'package:flutter/material.dart';

import '../../../core/widgets/voyo_widgets.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../authentication/bloc/auth_bloc.dart';
import '../../../core/widgets/page_sections.dart';
import '../../../core/widgets/draft_guard.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _id = TextEditingController();
  bool _saveRequested = false;
  bool _saved = false;
  late String _initialName, _initialId;
  bool get _dirty => _name.text.trim() != _initialName || _id.text.trim() != _initialId;
  void _changed() => setState(() {});
  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthBloc>().state.profile;
    _name.text = profile?.fullName ?? '';
    _id.text = profile?.studentStaffId ?? '';
    _initialName = _name.text.trim();
    _initialId = _id.text.trim();
    _name.addListener(_changed);
    _id.addListener(_changed);
  }

  @override
  void dispose() {
    _name.dispose();
    _id.dispose();
    super.dispose();
  }

  void _save() {
    if (!_dirty || _saveRequested) return;
    if (!_formKey.currentState!.validate()) return;
    _saveRequested = true;
    context.read<AuthBloc>().add(AuthProfileUpdated(_name.text.trim(), _id.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final busy = auth.status == AuthStatus.loading;
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.failure) _saveRequested = false;
        if (state.status == AuthStatus.authenticated && _saveRequested) {
          _saveRequested = false;
          setState(() => _saved = true);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated successfully!')));
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.pop(context);
          });
        }
      },
      child: DraftGuard(
        hasChanges: !_saved && _dirty,
        busy: busy,
        child: VoyoScaffold(
          appBar: AppBar(title: const Text('Edit profile')),
          bottomNavigationBar: PageActionBar(
            child: VoyoAction(onPressed: busy || !_dirty ? null : _save, child: Text(busy ? 'Saving…' : 'Save')),
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              children: [
                const PageIntro(
                  eyebrow: '',
                  title: 'Your details',
                  subtitle: 'Keep your university information up to date.',
                ),
                if (auth.status == AuthStatus.failure && auth.message != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Semantics(liveRegion: true, child: Text(auth.message!, style: AppTextStyles.error)),
                  ),
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Please enter your full name' : null,
                ),
                const SizedBox(height: AppSpacing.xl),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    helperText: "Email can't be changed",
                    suffixIcon: Icon(AppIcons.lock),
                  ),
                  child: SelectableText(auth.profile?.email ?? '', style: AppTextStyles.body),
                ),
                const SizedBox(height: AppSpacing.xl),
                TextFormField(
                  controller: _id,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: busy ? null : (_) => _save(),
                  enabled: !busy,
                  decoration: InputDecoration(labelText: auth.profile?.role == 'lecturer' ? 'Staff ID' : 'Student ID'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Please enter your ID' : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
