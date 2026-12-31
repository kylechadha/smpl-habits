import 'package:material_ui/material_ui.dart';
import '../theme.dart';
import 'habit_form_fields.dart';

const _sections = [
  (
    'Health',
    'A habit starts at 100%. It stays there until you miss a day. Today never counts as a miss, because it is not over yet.',
  ),
  (
    'Weekly habits',
    'A habit of 5 times per week has 2 rest days. Rest days are free. Health drops only when you skip more days than that.',
  ),
  (
    'Misses',
    'The first miss costs 5%. Each miss in a row costs a little more. A miss costs a weekly habit half as much.',
  ),
  (
    'Recovery',
    'Each log adds health, up to your weekly target. Recovery is faster when health is low.',
  ),
  (
    'Forgot to log?',
    'Swipe a habit left to log any of the last 7 days. This also works without a connection.',
  ),
  (
    'Pause and reset',
    'Long press a habit to pause it, or to reset its score to 100%. Your history stays.',
  ),
  (
    'New habits',
    'The first days are free, so you have time to start.',
  ),
];

/// Show how health works as a bottom sheet
void showHelpSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      final colors = AppColors.of(context);
      return HabitSheet(
        children: [
          Text(
            'How it works',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: colors.text,
            ),
          ),
          for (final (title, content) in _sections) ...[
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              content,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      );
    },
  );
}
