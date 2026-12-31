import 'package:material_ui/material_ui.dart';
import '../theme.dart';

/// Ask the user to confirm an action. Returns true only if they confirm.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  required Color actionColor,
}) async {
  final colors = AppColors.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: colors.text,
        ),
      ),
      content: Text(
        message,
        style: TextStyle(fontSize: 15, color: colors.textSecondary),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: _label('Cancel', colors.textSecondary),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: _label(action, actionColor),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

Widget _label(String text, Color color) {
  return Text(
    text,
    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color),
  );
}

/// Show a message if the server rejects a write. A write without a connection
/// does not fail. It waits on the phone.
void reportFailure(BuildContext context, Future<void> write, String message) {
  final messenger = ScaffoldMessenger.of(context);
  write.catchError((Object _) {
    if (messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  });
}
