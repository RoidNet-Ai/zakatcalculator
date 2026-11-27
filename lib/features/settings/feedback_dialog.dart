import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/feedback_service.dart';

/// Feedback form that writes to Firestore. Email is optional.
Future<void> showFeedbackDialog(BuildContext context) async {
  final msg = TextEditingController();
  final email = TextEditingController();
  final messenger = ScaffoldMessenger.of(context);
  final lang = context.lang;
  final thanks = context.t('feedbackThanks');
  final failed = context.t('feedbackFailed');
  var sending = false;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(ctx.t('feedbackTitle')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: msg,
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  labelText: ctx.t('feedbackMsgHint'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: ctx.t('feedbackEmailHint'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ctx.t('feedbackNote'),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: sending ? null : () => Navigator.pop(ctx),
            child: Text(ctx.t('cancel')),
          ),
          FilledButton(
            onPressed: sending
                ? null
                : () async {
                    if (msg.text.trim().isEmpty) return;
                    setState(() => sending = true);
                    final ok = await FeedbackService.send(
                      message: msg.text,
                      email: email.text,
                      language: lang,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    messenger
                      ..clearSnackBars()
                      ..showSnackBar(SnackBar(content: Text(ok ? thanks : failed)));
                  },
            child: Text(ctx.t('feedbackSend')),
          ),
        ],
      ),
    ),
  );
  msg.dispose();
  email.dispose();
}
