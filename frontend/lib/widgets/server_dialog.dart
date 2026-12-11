import 'package:flutter/material.dart';

import '../state/directory_controller.dart';
import '../theme/app_theme.dart';

/// Lets the person point the app at the Laravel server, e.g. a real phone
/// that must use the computer's Wi-Fi IP. The address is checked before it
/// is accepted and is remembered on the device.
Future<void> showServerDialog(BuildContext context, DirectoryController c) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ServerDialog(controller: c),
  );
}

class _ServerDialog extends StatefulWidget {
  const _ServerDialog({required this.controller});
  final DirectoryController controller;

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  late final TextEditingController _field = TextEditingController(
    text: widget.controller.serverUrl ?? '',
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Server address'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter the IP address of the computer running the Laravel API. '
              'Port 8000 and /api are added for you.',
              style: text.bodyMedium?.copyWith(color: AppColors.inkSoft),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('server-field'),
              controller: _field,
              enabled: !_busy,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                hintText: '192.168.1.5',
                errorText: _error,
                errorMaxLines: 6,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) =>
                  _run(() => widget.controller.changeServer(_field.text)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => _run(widget.controller.resetServer),
          child: const Text('Auto-detect'),
        ),
        FilledButton(
          onPressed: _busy
              ? null
              : () => _run(() => widget.controller.changeServer(_field.text)),
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Connect'),
        ),
      ],
    );
  }
}
