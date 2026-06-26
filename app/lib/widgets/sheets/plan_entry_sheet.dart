import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:menstrudel/l10n/app_localizations.dart';
import 'package:menstrudel/models/plans/plan.dart';
import 'package:menstrudel/models/plans/plan_anchor_enum.dart';
import 'package:menstrudel/models/plans/plan_recurrence_enum.dart';

/// Bottom sheet for creating or editing a [Plan]. Pops with the populated
/// [Plan] on save, or null on dismiss.
class PlanEntrySheet extends StatefulWidget {
  final Plan? existingPlan;

  const PlanEntrySheet({super.key, this.existingPlan});

  @override
  State<PlanEntrySheet> createState() => _PlanEntrySheetState();
}

class _PlanEntrySheetState extends State<PlanEntrySheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;

  late PlanAnchor _anchor;
  late DateTime _date;
  late int _cycleOffsetDays;
  late PlanRecurrence _recurrence;
  late bool _reminderEnabled;
  late TimeOfDay _reminderTime;
  late int _reminderDaysBefore;

  @override
  void initState() {
    super.initState();
    final plan = widget.existingPlan;
    _titleController = TextEditingController(text: plan?.title ?? '');
    _noteController = TextEditingController(text: plan?.note ?? '');
    _anchor = plan?.anchor ?? PlanAnchor.fixedDate;
    _date = plan?.date ?? DateTime.now().add(const Duration(days: 1));
    _cycleOffsetDays = plan?.cycleOffsetDays ?? -2;
    _recurrence = plan?.recurrence ?? PlanRecurrence.none;
    _reminderEnabled = plan?.reminderEnabled ?? false;
    _reminderTime = plan?.reminderTime ?? const TimeOfDay(hour: 9, minute: 0);
    _reminderDaysBefore = plan?.reminderDaysBefore ?? 0;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(context: context, initialTime: _reminderTime);
    if (picked != null) setState(() => _reminderTime = picked);
  }

  void _save() {
    final l10n = AppLocalizations.of(context)!;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.plan_titleRequiredError)),
      );
      return;
    }

    final note = _noteController.text.trim();
    final plan = Plan(
      id: widget.existingPlan?.id,
      title: title,
      note: note.isEmpty ? null : note,
      anchor: _anchor,
      date: _anchor == PlanAnchor.fixedDate ? _date : null,
      cycleOffsetDays: _anchor == PlanAnchor.cycleRelative ? _cycleOffsetDays : null,
      recurrence: _recurrence,
      reminderEnabled: _reminderEnabled,
      reminderTime: _reminderTime,
      reminderDaysBefore: _reminderDaysBefore,
    );

    Navigator.of(context).pop(plan);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEditing = widget.existingPlan != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing ? l10n.plan_editTitle : l10n.plan_addTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.plan_titleLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.plan_noteLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<PlanAnchor>(
              segments: [
                ButtonSegment(
                  value: PlanAnchor.fixedDate,
                  label: Text(l10n.plan_anchorFixed),
                  icon: const Icon(Icons.event),
                ),
                ButtonSegment(
                  value: PlanAnchor.cycleRelative,
                  label: Text(l10n.plan_anchorCycle),
                  icon: const Icon(Icons.autorenew),
                ),
              ],
              selected: {_anchor},
              onSelectionChanged: (s) => setState(() => _anchor = s.first),
            ),
            const SizedBox(height: 8),
            if (_anchor == PlanAnchor.fixedDate)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: Text(l10n.date),
                trailing: Text(
                  DateFormat('dd/MM/yyyy').format(_date),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onTap: _pickDate,
              )
            else
              _buildCycleOffsetPicker(l10n),
            DropdownButtonFormField<PlanRecurrence>(
              initialValue: _recurrence,
              decoration: InputDecoration(
                labelText: l10n.plan_recurrenceLabel,
                border: const OutlineInputBorder(),
              ),
              items: PlanRecurrence.values
                  .map((r) => DropdownMenuItem(
                        value: r,
                        child: Text(r.getDisplayName(l10n)),
                      ))
                  .toList(),
              onChanged: (r) => setState(() => _recurrence = r ?? PlanRecurrence.none),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.plan_reminderToggle),
              value: _reminderEnabled,
              onChanged: (v) => setState(() => _reminderEnabled = v),
            ),
            if (_reminderEnabled) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.settingsScreen_notificationTime),
                trailing: Text(
                  _reminderTime.format(context),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onTap: _pickReminderTime,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.settingsScreen_remindMeBefore),
                trailing: DropdownButton<int>(
                  value: _reminderDaysBefore,
                  items: [0, 1, 2, 3]
                      .map((d) => DropdownMenuItem(
                            value: d,
                            child: Text(d == 0 ? l10n.today : l10n.dayCount(d)),
                          ))
                      .toList(),
                  onChanged: (d) => setState(() => _reminderDaysBefore = d ?? 0),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: Text(isEditing ? l10n.save : l10n.plan_addTitle),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCycleOffsetPicker(AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(child: Text(l10n.plan_offsetBeforePeriod)),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: () => setState(() => _cycleOffsetDays--),
        ),
        Text(
          '${-_cycleOffsetDays}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: () => setState(() => _cycleOffsetDays++),
        ),
      ],
    );
  }
}
