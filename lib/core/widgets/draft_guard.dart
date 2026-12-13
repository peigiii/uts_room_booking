import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Protects edits when the user leaves a form; submission controls remain in the form.
class DraftGuard extends StatefulWidget {
  const DraftGuard({
    super.key,
    required this.hasChanges,
    required this.child,
    this.busy = false,
    this.title = 'Discard changes?',
    this.message = 'Your unsaved changes will be lost.',
    this.leaveLabel = 'Discard changes',
  });
  final bool hasChanges, busy;
  final String title, message, leaveLabel;
  final Widget child;
  @override
  State<DraftGuard> createState() => _DraftGuardState();
}

class _DraftGuardState extends State<DraftGuard> {
  bool _allowPop = false, _asking = false;
  Future<void> _onPop(bool didPop, Object? result) async {
    if (didPop || widget.busy || !widget.hasChanges || _asking) return;
    _asking = true;
    FocusManager.instance.primaryFocus?.unfocus();
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(widget.title),
        content: Text(widget.message),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(widget.leaveLabel),
          ),
          FilledButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Keep editing')),
        ],
      ),
    );
    _asking = false;
    if (!mounted || leave != true || widget.busy || ModalRoute.of(context)?.isCurrent != true) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop(result);
    });
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: _allowPop || (!widget.busy && !widget.hasChanges),
    onPopInvokedWithResult: _onPop,
    child: widget.child,
  );
}
