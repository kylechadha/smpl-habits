import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/habit.dart';
import '../providers/habits_provider.dart';
import '../providers/logs_provider.dart';
import '../services/habit_service.dart';
import '../theme.dart';
import 'confirm_dialog.dart';
import 'habit_form_fields.dart';

/// Bottom sheet modal for editing an existing habit
class EditHabitModal extends ConsumerStatefulWidget {
  final Habit habit;

  const EditHabitModal({super.key, required this.habit});

  @override
  ConsumerState<EditHabitModal> createState() => _EditHabitModalState();
}

class _EditHabitModalState extends ConsumerState<EditHabitModal> {
  late final _nameController = TextEditingController(text: widget.habit.name);
  late String _frequencyType = widget.habit.frequencyType;
  late int _weeklyCount =
      widget.habit.isDaily ? 5 : widget.habit.frequencyCount;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// Start a write and close the sheet. The write finishes in the background.
  void _run(Future<void> Function(HabitService) write, String failure) {
    final service = ref.read(habitServiceProvider);
    if (service == null) return;
    reportFailure(context, write(service), failure);
    Navigator.of(context).pop();
  }

  void _save() {
    _run(
      (service) => service.updateHabit(
        habitId: widget.habit.id,
        name: _nameController.text.trim(),
        frequencyType: _frequencyType,
        frequencyCount: _frequencyType == 'daily' ? 1 : _weeklyCount,
      ),
      'Could not update the habit',
    );
  }

  void _togglePause() {
    _run(
      (service) =>
          service.setPaused(widget.habit.id, isPaused: !widget.habit.isPaused),
      'Could not change the pause',
    );
  }

  Future<void> _confirmReset() async {
    final confirmed = await confirmAction(
      context,
      title: 'Reset score?',
      message: 'Health will reset to 100%. Your log history will be kept.',
      action: 'Reset',
      actionColor: AppColors.yellow,
    );
    if (!confirmed || !mounted) return;
    _run(
      (service) => service.resetHealth(widget.habit.id),
      'Could not reset the score',
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await confirmAction(
      context,
      title: 'Delete habit?',
      message:
          'This will permanently delete "${widget.habit.name}" and all its logs. This cannot be undone.',
      action: 'Delete',
      actionColor: AppColors.red,
    );
    if (!confirmed || !mounted) return;
    final logs = ref.read(habitLogsProvider(widget.habit.id));
    _run(
      (service) =>
          service.deleteHabit(widget.habit.id, logs.map((log) => log.id)),
      'Could not delete the habit',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isPaused = widget.habit.isPaused;

    return HabitSheet(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Edit habit',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: colors.text,
                ),
              ),
            ),
            IconButton(
              onPressed: _togglePause,
              tooltip: isPaused ? 'Resume' : 'Pause',
              icon: Icon(
                isPaused
                    ? Icons.play_circle_outline
                    : Icons.pause_circle_outline,
                color: colors.textSecondary,
              ),
            ),
            IconButton(
              onPressed: _confirmReset,
              tooltip: 'Reset score',
              icon: const Icon(Icons.restart_alt, color: AppColors.yellow),
            ),
            IconButton(
              onPressed: _confirmDelete,
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline, color: AppColors.red),
            ),
          ],
        ),
        const SizedBox(height: 24),
        HabitForm(
          nameController: _nameController,
          frequencyType: _frequencyType,
          weeklyCount: _weeklyCount,
          onTypeChanged: (type) => setState(() => _frequencyType = type),
          onCountChanged: (count) => setState(() => _weeklyCount = count),
          saveLabel: 'Save changes',
          onSave: _save,
        ),
      ],
    );
  }
}

/// Shows the edit habit modal as a bottom sheet
void showEditHabitModal(BuildContext context, Habit habit) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => EditHabitModal(habit: habit),
  );
}
