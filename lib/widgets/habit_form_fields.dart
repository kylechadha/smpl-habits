import 'package:material_ui/material_ui.dart';
import '../theme.dart';

const _maxNameLength = 50;

/// The bottom sheet frame that the add and edit modals share
class HabitSheet extends StatelessWidget {
  final List<Widget> children;

  const HabitSheet({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            12,
            24,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.empty,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// The name, frequency, and save button that the add and edit modals share
class HabitForm extends StatelessWidget {
  final TextEditingController nameController;
  final String frequencyType;
  final int weeklyCount;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<int> onCountChanged;
  final String saveLabel;
  final VoidCallback onSave;

  const HabitForm({
    super.key,
    required this.nameController,
    required this.frequencyType,
    required this.weeklyCount,
    required this.onTypeChanged,
    required this.onCountChanged,
    required this.saveLabel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('NAME'),
        const SizedBox(height: 8),
        ValueListenableBuilder(
          valueListenable: nameController,
          builder: (context, value, _) => _NameInput(
            controller: nameController,
            isTooLong: value.text.length > _maxNameLength,
          ),
        ),
        const SizedBox(height: 24),
        const _FieldLabel('FREQUENCY'),
        const SizedBox(height: 8),
        _FrequencyToggle(selected: frequencyType, onChanged: onTypeChanged),
        if (frequencyType == 'weekly') ...[
          const SizedBox(height: 16),
          _WeeklyPicker(selected: weeklyCount, onChanged: onCountChanged),
        ],
        const SizedBox(height: 32),
        ValueListenableBuilder(
          valueListenable: nameController,
          builder: (context, value, _) => _SaveButton(
            label: saveLabel,
            onPressed: value.text.trim().isNotEmpty &&
                    value.text.length <= _maxNameLength
                ? onSave
                : null,
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.of(context).textSecondary,
      ),
    );
  }
}

class _NameInput extends StatelessWidget {
  final TextEditingController controller;
  final bool isTooLong;

  const _NameInput({required this.controller, required this.isTooLong});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    OutlineInputBorder border(Color? color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: color == null
              ? BorderSide.none
              : BorderSide(color: color, width: 2),
        );

    return TextField(
      controller: controller,
      textCapitalization: TextCapitalization.sentences,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w500,
        color: isTooLong ? AppColors.red : colors.text,
      ),
      decoration: InputDecoration(
        hintText: 'e.g., Exercise, Read, Meditate',
        hintStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: colors.textMuted,
        ),
        filled: true,
        fillColor: colors.background,
        focusedBorder: border(isTooLong ? AppColors.red : AppColors.blue),
        enabledBorder: border(isTooLong ? AppColors.red : null),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }
}

class _FrequencyToggle extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _FrequencyToggle({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final (type, label) in const [
            ('daily', 'Daily'),
            ('weekly', 'Weekly'),
          ])
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(type),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: type == selected ? colors.segment : null,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      if (type == selected)
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                    ],
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color:
                          type == selected ? colors.text : colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WeeklyPicker extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _WeeklyPicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          spacing: 6,
          children: [
            for (int count = 1; count <= 7; count++)
              Expanded(
                child: GestureDetector(
                  onTap: () => onChanged(count),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: count == selected
                          ? colors.primary
                          : colors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: count == selected
                            ? colors.onPrimary
                            : colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'times per week',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: colors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _SaveButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _SaveButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: colors.empty,
          disabledForegroundColor: colors.textMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
