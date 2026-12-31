import 'package:material_ui/material_ui.dart';
import '../models/habit.dart';
import '../theme.dart';

/// A single habit card showing name and health bar
class HabitRow extends StatelessWidget {
  final Habit habit;
  final bool isLoggedToday;
  final int weeklyLogsCount;
  final double health;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget? dragHandle;

  const HabitRow({
    super.key,
    required this.habit,
    required this.isLoggedToday,
    required this.weeklyLogsCount,
    required this.health,
    required this.onTap,
    this.onLongPress,
    this.dragHandle,
  });

  String get _semanticLabel {
    if (habit.isPaused) return '${habit.name}: paused';
    final week = habit.isWeekly
        ? ', $weeklyLogsCount of ${habit.frequencyCount} this week'
        : '';
    return '${habit.name}: ${health.round()}% health$week';
  }

  /// Subtle dimming for completed or paused habits
  double get _dimAlpha => (isLoggedToday || habit.isPaused) ? 0.5 : 1.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Semantics(
            label: _semanticLabel,
            checked: isLoggedToday,
            excludeSemantics: true,
            child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 16, top: 14, bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (dragHandle != null) ...[
                  SizedBox(
                    height: 44,
                    child: Center(child: dragHandle!),
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: isLoggedToday
                          ? Padding(
                              key: const ValueKey('checked'),
                              padding: const EdgeInsets.only(right: 10),
                              child: _buildCheckmark(),
                            )
                          : const SizedBox.shrink(
                              key: ValueKey('unchecked'),
                            ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              habit.name,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: colors.text.withValues(alpha: _dimAlpha),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (habit.isPaused) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: colors.track,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'PAUSED',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (habit.isWeekly && !habit.isPaused) _buildWeeklyPips(colors),
                  ],
                ),
                const SizedBox(height: 8),
                if (habit.isPaused)
                  Text(
                    'Long press to resume',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: colors.textMuted,
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: Opacity(
                          opacity: _dimAlpha,
                          child: _buildHealthBar(colors),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${health.round()}%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: healthColors(health).$1.withValues(alpha: _dimAlpha),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _buildCheckmark() {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: AppColors.green,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.check,
        color: Colors.white,
        size: 14,
      ),
    );
  }

  Widget _buildWeeklyPips(AppColors colors) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < habit.frequencyCount; i++) ...[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: i < weeklyLogsCount
                  ? AppColors.green
                  : colors.empty,
              shape: BoxShape.circle,
            ),
          ),
          if (i < habit.frequencyCount - 1) const SizedBox(width: 4),
        ],
        const SizedBox(width: 6),
        Text(
          '$weeklyLogsCount/${habit.frequencyCount}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: colors.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildHealthBar(AppColors colors) {
    final fillWidth = (health / 100).clamp(0.0, 1.0);
    final (start, end) = healthColors(health);

    return Container(
      height: 6,
      decoration: BoxDecoration(
        color: colors.track,
        borderRadius: BorderRadius.circular(3),
      ),
      child: AnimatedFractionallySizedBox(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: Alignment.centerLeft,
        widthFactor: fillWidth,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [start, end],
            ),
            borderRadius: BorderRadius.circular(3),
            boxShadow: health >= 100
                ? [
                    BoxShadow(
                      color: AppColors.blue.withValues(alpha: 0.5),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
}
