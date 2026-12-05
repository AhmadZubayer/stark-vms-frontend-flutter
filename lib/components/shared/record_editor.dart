import 'package:flutter/material.dart';

import 'fleet_menu.dart';
import 'record_card.dart';

import '../../core/models/api_model.dart';
import 'editor_panel.dart';

enum EditKind { text, date, money, notes }

class EditField {
  const EditField(
    this.key,
    this.label, {
    this.required = false,
    this.kind = EditKind.text,
    this.choices = const {},
    this.limit,
    this.email = false,
  });
  final String key;
  final String label;
  final bool required;
  final EditKind kind;
  final Map<String, String> choices;
  final int? limit;
  final bool email;
}

typedef EditorTools =
    Widget Function(
      BuildContext context,
      ValueChanged<Json> apply,
      String? Function(String) selection,
    );

Future<bool> editRecord(
  BuildContext context, {
  required String title,
  required List<EditField> fields,
  required Future<void> Function(Json) save,
  Json initial = const {},
  EditorTools? tools,
  String submit = 'Save',
  String successMessage = 'Changes saved.',
  Widget Function(bool enabled)? leading,
  Widget Function(bool enabled)? trailing,
}) async =>
    await showEditorPanel<bool>(
      context,
      (_) => _RecordEditor(
        title,
        fields,
        initial,
        save,
        tools,
        submit,
        successMessage,
        leading,
        trailing,
      ),
    ) ??
    false;

class _RecordEditor extends StatefulWidget {
  const _RecordEditor(
    this.title,
    this.fields,
    this.initial,
    this.save,
    this.tools,
    this.submit,
    this.successMessage,
    this.leading,
    this.trailing,
  );
  final String title;
  final List<EditField> fields;
  final Json initial;
  final Future<void> Function(Json) save;
  final EditorTools? tools;
  final String submit;
  final String successMessage;
  final Widget Function(bool enabled)? leading;
  final Widget Function(bool enabled)? trailing;
  @override
  State<_RecordEditor> createState() => _RecordEditorState();
}

class _RecordEditorState extends State<_RecordEditor> {
  final _form = GlobalKey<FormState>();
  late final _controllers = {
    for (final field in widget.fields.where((field) => field.choices.isEmpty))
      field.key: TextEditingController(text: widget.initial.text(field.key)),
  };
  late final _choices = {
    for (final field in widget.fields.where(
      (field) => field.choices.isNotEmpty,
    ))
      field.key: widget.initial[field.key]?.toString(),
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _apply(Json fields) {
    for (final entry in fields.entries) {
      if (entry.value != null) {
        _controllers[entry.key]?.text = entry.value.toString();
      }
    }
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final data = <String, dynamic>{..._choices};
    for (final field in widget.fields.where((field) => field.choices.isEmpty)) {
      final value = _controllers[field.key]!.text.trim();
      data[field.key] = value.isEmpty
          ? null
          : field.kind == EditKind.money
          ? num.parse(value)
          : value;
    }
    try {
      await widget.save(data);
      if (mounted) {
        showToast(context, widget.successMessage);
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = '$error';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => EditorPanel(
    title: widget.title,
    canClose: !_saving,
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving…' : widget.submit),
      ),
    ],
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.leading case final leading?) ...[
            leading(!_saving),
            const SizedBox(height: 14),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 14.0;
              final width = constraints.maxWidth;
              final column = width >= 470 ? (width - gap) / 2 : width;
              return Wrap(
                spacing: gap,
                runSpacing: 13,
                children: [
                  for (final field in widget.fields)
                    SizedBox(
                      width: field.kind == EditKind.notes ? width : column,
                      child: EditorFieldInput(
                        field: field,
                        controller: _controllers[field.key],
                        choice: _choices[field.key],
                        onChoice: (value) => _choices[field.key] = value,
                        enabled: !_saving,
                      ),
                    ),
                ],
              );
            },
          ),
          if (widget.trailing case final trailing?) ...[
            const SizedBox(height: 18),
            trailing(!_saving),
          ],
          if (widget.tools case final tools?) ...[
            const SizedBox(height: 18),
            tools(context, _apply, (key) => _choices[key]),
          ],
          if (_error case final error?) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    ),
  );
}

class EditorFieldInput extends StatelessWidget {
  const EditorFieldInput({
    super.key,
    required this.field,
    this.controller,
    this.choice,
    this.onChoice,
    this.enabled = true,
  });

  final EditField field;
  final TextEditingController? controller;
  final String? choice;
  final ValueChanged<String?>? onChoice;
  final bool enabled;
  String? _validate(EditField field, String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return field.required ? 'Required' : null;
    if (field.limit != null && text.length > field.limit!) {
      return 'Maximum ${field.limit} characters';
    }
    if (field.email && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return 'Enter a valid email';
    }
    if (field.kind == EditKind.money &&
        !RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(text)) {
      return 'Enter a non-negative amount with up to two decimal places';
    }
    if (field.kind == EditKind.date) {
      final date = DateTime.tryParse(text);
      if (date == null ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text) ||
          date.toIso8601String().substring(0, 10) != text) {
        return 'Use YYYY-MM-DD';
      }
    }
    return null;
  }

  Future<void> _pickDate(BuildContext context) async {
    final target = controller!;
    final minimum = DateTime(1900);
    final maximum = DateTime(2100, 12, 31);
    final current = DateTime.tryParse(target.text);
    final eligible =
        current != null &&
        !current.isBefore(minimum) &&
        !current.isAfter(maximum);
    final selected = await showDatePicker(
      context: context,
      initialDate: eligible ? current : DateTime.now(),
      firstDate: minimum,
      lastDate: maximum,
      helpText: field.label,
    );
    if (selected != null && context.mounted) {
      target.text = selected.toIso8601String().substring(0, 10);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDate = field.kind == EditKind.date;
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(fontSize: 13);
    final control = field.choices.isNotEmpty
        ? FleetSelect(
            options: field.choices,
            value: choice,
            onChanged: enabled ? onChoice : null,
            validator: (value) => _validate(field, value),
          )
        : TextFormField(
            controller: controller,
            style: style,
            enabled: enabled,
            maxLines: field.kind == EditKind.notes ? 3 : 1,
            decoration: InputDecoration(
              hintText: isDate ? 'YYYY-MM-DD' : null,
              suffixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 34,
              ),
              suffixIcon: isDate
                  ? IconButton(
                      tooltip: 'Pick ${field.label.toLowerCase()}',
                      iconSize: 16,
                      visualDensity: VisualDensity.compact,
                      onPressed: enabled ? () => _pickDate(context) : null,
                      icon: const Icon(Icons.calendar_today_outlined),
                    )
                  : null,
            ),
            keyboardType: switch (field.kind) {
              EditKind.date => TextInputType.datetime,
              EditKind.money => const TextInputType.numberWithOptions(
                decimal: true,
              ),
              _ =>
                field.email ? TextInputType.emailAddress : TextInputType.text,
            },
            validator: (value) => _validate(field, value),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            field.label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Semantics(label: field.label, child: control),
      ],
    );
  }
}
