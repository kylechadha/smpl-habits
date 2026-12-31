import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/habits_provider.dart';
import '../theme.dart';
import 'confirm_dialog.dart';
import 'habit_form_fields.dart';

/// Bottom sheet modal for adding a new habit
class AddHabitModal extends ConsumerStatefulWidget {
  const AddHabitModal({super.key});

  @override
  ConsumerState<AddHabitModal> createState() => _AddHabitModalState();
}

class _AddHabitModalState extends ConsumerState<AddHabitModal> {
  final _nameController = TextEditingController();
  String _frequencyType = 'weekly';
  int _weeklyCount = 5;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final service = ref.read(habitServiceProvider);
    if (service == null) return;

    // The highest sort order plus 1 avoids duplicates after a delete
    final habits = ref.read(habitsProvider).value ?? [];
    final write = service.createHabit(
      name: _nameController.text.trim(),
      frequencyType: _frequencyType,
      frequencyCount: _frequencyType == 'daily' ? 1 : _weeklyCount,
      sortOrder: habits.fold(-1, (last, h) => max(last, h.sortOrder)) + 1,
    );
    reportFailure(context, write, 'Could not create the habit');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return HabitSheet(
      children: [
        Text(
          'New habit',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: colors.text,
          ),
        ),
        const SizedBox(height: 24),
        HabitForm(
          nameController: _nameController,
          frequencyType: _frequencyType,
          weeklyCount: _weeklyCount,
          onTypeChanged: (type) => setState(() => _frequencyType = type),
          onCountChanged: (count) => setState(() => _weeklyCount = count),
          saveLabel: 'Save habit',
          onSave: _save,
        ),
      ],
    );
  }
}

/// Shows the add habit modal as a bottom sheet
void showAddHabitModal(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const AddHabitModal(),
  );
}
