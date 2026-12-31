import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/day_provider.dart';
import '../providers/logs_provider.dart';
import '../theme.dart';
import '../utils/date_utils.dart';
import 'confirm_dialog.dart';

/// 7-day backfill drawer showing in swipe action
class BackfillDrawer extends ConsumerWidget {
  final String habitId;

  const BackfillDrawer({super.key, required this.habitId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(currentDayProvider);
    final loggedDates = {
      for (final log in ref.watch(habitLogsProvider(habitId))) log.loggedDate,
    };

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.of(context).drawer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // The last 7 days, so yesterday is always there
          for (int daysAgo = 6; daysAgo >= 0; daysAgo--)
            Expanded(
              child: _buildDay(
                context,
                ref,
                addDays(today, -daysAgo),
                loggedDates,
                isToday: daysAgo == 0,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDay(
    BuildContext context,
    WidgetRef ref,
    DateTime date,
    Set<String> loggedDates, {
    required bool isToday,
  }) {
    final isLogged = loggedDates.contains(formatDateForStorage(date));

    void toggle() {
      HapticFeedback.selectionClick();
      final write = ref
          .read(logServiceProvider)
          ?.setLogged(habitId, date, logged: !isLogged);
      if (write != null) {
        reportFailure(context, write, 'Could not save the log');
      }
    }

    return Semantics(
      button: true,
      checked: isLogged,
      label: formatDisplayDate(date),
      excludeSemantics: true,
      onTap: toggle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              formatWeekday(date),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: isToday ? 1 : 0.6),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isLogged
                    ? AppColors.green
                    : Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isLogged
                      ? AppColors.green
                      : Colors.white.withValues(alpha: isToday ? 0.4 : 0.12),
                  width: 1.5,
                ),
              ),
              child: isLogged
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
