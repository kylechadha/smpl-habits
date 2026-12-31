import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../models/habit.dart';
import '../providers/day_provider.dart';
import '../providers/health_provider.dart';
import '../providers/logs_provider.dart';
import '../theme.dart';
import '../utils/date_utils.dart';
import '../utils/decay.dart';
import 'backfill_drawer.dart';
import 'confirm_dialog.dart';
import 'habit_row.dart';

/// Wrapper that provides log state to HabitRow with slidable backfill drawer
class HabitRowWrapper extends ConsumerStatefulWidget {
  final Habit habit;
  final int dragIndex;
  final VoidCallback? onLongPress;

  const HabitRowWrapper({
    super.key,
    required this.habit,
    required this.dragIndex,
    this.onLongPress,
  });

  @override
  ConsumerState<HabitRowWrapper> createState() => _HabitRowWrapperState();
}

class _HabitRowWrapperState extends ConsumerState<HabitRowWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 0.97), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.97, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    ));
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _toggleToday({required bool isLogged}) {
    final service = ref.read(logServiceProvider);
    if (service == null || widget.habit.isPaused) return;

    if (!isLogged) {
      HapticFeedback.mediumImpact();
      _animController.forward(from: 0);
    }
    reportFailure(
      context,
      service.setLogged(
        widget.habit.id,
        ref.read(currentDayProvider),
        logged: !isLogged,
      ),
      'Could not save the log',
    );
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final today = ref.watch(currentDayProvider);
    final logs = ref.watch(habitLogsProvider(habit.id));
    final todayStr = formatDateForStorage(today);
    final isLoggedToday = logs.any((log) => log.loggedDate == todayStr);

    return Slidable(
      key: ValueKey(habit.id),
      enabled: !habit.isPaused,
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 1.0,
        openThreshold: 0.15,
        closeThreshold: 0.15,
        children: [
          Expanded(child: BackfillDrawer(habitId: habit.id)),
        ],
      ),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: HabitRow(
          habit: habit,
          isLoggedToday: isLoggedToday,
          weeklyLogsCount: countWeekLogs(logs, today),
          health: ref.watch(habitHealthProvider(habit)),
          dragHandle: ReorderableDragStartListener(
            index: widget.dragIndex,
            child: const _DragDots(),
          ),
          onTap: () => _toggleToday(isLogged: isLoggedToday),
          onLongPress: widget.onLongPress,
        ),
      ),
    );
  }
}

/// A 2x3 grid of dots that shows where to drag
class _DragDots extends StatelessWidget {
  const _DragDots();

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 3.5,
      height: 3.5,
      decoration: BoxDecoration(
        color: AppColors.of(context).grip,
        shape: BoxShape.circle,
      ),
    );
    return Container(
      // The color makes the gaps between the dots draggable too
      color: Colors.transparent,
      padding: const EdgeInsets.only(right: 6),
      height: 44,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          for (int row = 0; row < 3; row++)
            Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [dot, dot]),
        ],
      ),
    );
  }
}
