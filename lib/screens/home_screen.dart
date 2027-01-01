import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/habit.dart';
import '../providers/auth_provider.dart';
import '../providers/day_provider.dart';
import '../providers/habits_provider.dart';
import '../providers/logs_provider.dart';
import '../theme.dart';
import '../utils/date_utils.dart';
import '../widgets/add_habit_modal.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/edit_habit_modal.dart';
import '../widgets/habit_row_wrapper.dart';
import '../widgets/help_sheet.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmAction(
      context,
      title: 'Sign out?',
      message: 'You need a connection to sign in again.',
      action: 'Sign out',
      actionColor: AppColors.red,
    );
    if (confirmed) await ref.read(authServiceProvider).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Habits',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: colors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          spacing: 10,
                          children: [
                            Text(
                              formatDisplayDate(ref.watch(currentDayProvider)),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: colors.textMuted,
                              ),
                            ),
                            const _UnsyncedLabel(),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'How it works',
                    icon: Icon(Icons.help_outline, color: colors.textMuted, size: 22),
                    onPressed: () => showHelpSheet(context),
                  ),
                  IconButton(
                    tooltip: 'Sign out',
                    icon: Icon(Icons.logout, color: colors.textMuted, size: 22),
                    onPressed: () => _confirmSignOut(context, ref),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(ref)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add habit',
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () => showAddHabitModal(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody(WidgetRef ref) {
    final habitsAsync = ref.watch(habitsProvider);
    final logsAsync = ref.watch(logsProvider);

    if (habitsAsync.hasValue && logsAsync.hasValue) {
      final habits = habitsAsync.requireValue;
      return habits.isEmpty ? const _EmptyState() : _HabitList(habits: habits);
    }
    if (habitsAsync.hasError || logsAsync.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Could not load your habits: ${habitsAsync.error ?? logsAsync.error}',
          ),
        ),
      );
    }
    return const Center(child: CircularProgressIndicator());
  }
}

/// Tells the user that new logs are safe on the phone. It fades in only after
/// a few seconds, because with a connection a sync takes less than one.
class _UnsyncedLabel extends ConsumerWidget {
  const _UnsyncedLabel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUnsynced = ref.watch(hasUnsyncedLogsProvider).value ?? false;
    final color = AppColors.of(context).textMuted;

    return AnimatedOpacity(
      opacity: isUnsynced ? 1 : 0,
      duration: Duration(seconds: isUnsynced ? 3 : 0),
      curve: const Interval(0.9, 1),
      child: Row(
        spacing: 4,
        children: [
          Icon(Icons.cloud_off, size: 14, color: color),
          Text(
            'Saved on phone',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitList extends ConsumerStatefulWidget {
  final List<Habit> habits;

  const _HabitList({required this.habits});

  @override
  ConsumerState<_HabitList> createState() => _HabitListState();
}

class _HabitListState extends ConsumerState<_HabitList> {
  // A local copy, so a dropped row stays in place until Firestore answers
  late List<Habit> _habits = widget.habits;

  @override
  void didUpdateWidget(_HabitList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.habits != oldWidget.habits) _habits = widget.habits;
  }

  void _reorder(int oldIndex, int newIndex) {
    final reordered = List.of(_habits);
    reordered.insert(newIndex, reordered.removeAt(oldIndex));
    setState(() => _habits = reordered);

    final write = ref
        .read(habitServiceProvider)
        ?.reorderHabits([for (final habit in reordered) habit.id]);
    if (write != null) {
      reportFailure(context, write, 'Could not save the new order');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      padding: EdgeInsets.only(
        top: 8,
        bottom: MediaQuery.paddingOf(context).bottom + 100,
      ),
      buildDefaultDragHandles: false,
      itemCount: _habits.length,
      proxyDecorator: (child, index, animation) => Material(
        elevation: 4,
        color: Colors.transparent,
        shadowColor: Colors.black26,
        child: child,
      ),
      onReorderItem: _reorder,
      itemBuilder: (context, index) {
        final habit = _habits[index];
        return HabitRowWrapper(
          key: ValueKey(habit.id),
          habit: habit,
          dragIndex: index,
          onLongPress: () => showEditHabitModal(context, habit),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Align(
      alignment: const Alignment(0, -0.2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 64,
            color: colors.textMuted.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No habits yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap + to add your first habit',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
