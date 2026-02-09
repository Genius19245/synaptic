import 'package:flutter/material.dart';

import '../services/parent_notification_service.dart';
import '../theme/synaptiq_theme.dart';

/// Dialog to enter or edit parent email and send an achievement notification; supports "Save for daily use".
class NotifyParentEmailDialog extends StatefulWidget {
  const NotifyParentEmailDialog({
    super.key,
    required this.topic,
    required this.category,
    required this.onDismiss,
  });

  final String topic;
  final String category;
  final VoidCallback onDismiss;

  @override
  State<NotifyParentEmailDialog> createState() => _NotifyParentEmailDialogState();
}

class _NotifyParentEmailDialogState extends State<NotifyParentEmailDialog> {
  late TextEditingController _controller;
  bool _saveForDailyUse = true;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    ParentNotificationService.getSavedParentEmail().then((email) {
      if (mounted && email != null && email.isNotEmpty) {
        _controller.text = email;
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasEmail = _controller.text.trim().isNotEmpty;
    return AlertDialog(
      title: const Text('Notify parent via email'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Parent email is saved for this user and used for notifications and daily updates. '
              'Edit below or use your saved email and tap Send.',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Parent email (required)',
                hintText: 'parent@example.com',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _saveForDailyUse,
              onChanged: (v) => setState(() => _saveForDailyUse = v ?? true),
              title: const Text('Save for daily use', style: TextStyle(fontSize: 14)),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: widget.onDismiss,
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: hasEmail
              ? () async {
                  final email = _controller.text.trim();
                  if (email.isEmpty) return;
                  if (_saveForDailyUse) {
                    await ParentNotificationService.setSavedParentEmail(email);
                  }
                  final ok = await ParentNotificationService.sendAchievementEmail(
                    toEmail: email,
                    studentTopic: widget.topic,
                    category: widget.category,
                  );
                  if (!context.mounted) return;
                  widget.onDismiss();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Parent notified by email.'
                            : 'Email not sent (configure SendGrid API key to enable).',
                      ),
                      backgroundColor: ok ? SynaptiqTheme.checkGreen : Colors.orange.shade700,
                    ),
                  );
                }
              : null,
          style: FilledButton.styleFrom(backgroundColor: SynaptiqTheme.accent),
          child: const Text('Send'),
        ),
      ],
    );
  }
}
