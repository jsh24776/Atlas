import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../utils/firebase_error_mapper.dart';

Future<void> showSessionCancelConfirmation(
  BuildContext context,
  AtlasState state,
  CoachingSession session,
) async {
  if (session.status == SessionStatus.completed ||
      session.status == SessionStatus.cancelled) {
    return;
  }
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Cancel session?'),
      content: const Text(
        'This session will be cancelled. No sessions will be deducted and no commission will be created.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Keep session'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Cancel session'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  try {
    await state.cancelSession(session.id);
  } catch (error, stack) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(FirebaseErrorMapper.map(error, stackTrace: stack)),
      ),
    );
    return;
  }

  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Session cancelled.')),
  );
}
