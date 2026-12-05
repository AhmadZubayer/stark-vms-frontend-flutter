import 'package:flutter/material.dart';

import '../../../components/shared/record_editor.dart';
import '../../../core/models/api_model.dart';
import 'document_editor.dart';

class DocumentReviewFields extends StatelessWidget {
  const DocumentReviewFields({super.key, required this.suggestions});

  final Json suggestions;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return LayoutBuilder(
      builder: (context, bounds) {
        final width = (bounds.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            for (final field in documentDetailsFields)
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(field.label, style: style),
                    const SizedBox(height: 2),
                    SelectableText(
                      suggestions.text(field.key).isEmpty
                          ? '—'
                          : suggestions.text(field.key),
                      style: style?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class EditDocumentReviewFields extends StatefulWidget {
  const EditDocumentReviewFields({
    super.key,
    required this.suggestions,
    required this.onApply,
    required this.onCancel,
  });

  final Json suggestions;
  final ValueChanged<Json> onApply;
  final VoidCallback onCancel;

  @override
  State<EditDocumentReviewFields> createState() =>
      _EditDocumentReviewFieldsState();
}

class _EditDocumentReviewFieldsState extends State<EditDocumentReviewFields> {
  final _form = GlobalKey<FormState>();
  late final _controllers = {
    for (final field in documentDetailsFields)
      field.key: TextEditingController(
        text: widget.suggestions.text(field.key),
      ),
  };
  bool _invalidRange = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _apply() {
    if (!_form.currentState!.validate()) return;
    final issue = _controllers['issueDate']!.text.trim();
    final expiry = _controllers['expiryDate']!.text.trim();
    if (issue.isNotEmpty && expiry.isNotEmpty && expiry.compareTo(issue) < 0) {
      setState(() => _invalidRange = true);
      return;
    }
    widget.onApply({
      for (final entry in _controllers.entries)
        entry.key: entry.value.text.trim().isEmpty
            ? null
            : entry.value.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, bounds) {
            final width = bounds.maxWidth >= 410
                ? (bounds.maxWidth - 12) / 2
                : bounds.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                for (final field in documentDetailsFields)
                  SizedBox(
                    width: width,
                    child: EditorFieldInput(
                      field: field,
                      controller: _controllers[field.key],
                    ),
                  ),
              ],
            );
          },
        ),
        if (_invalidRange)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Expiry date cannot precede issue date.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: Wrap(
            spacing: 6,
            children: [
              TextButton(
                onPressed: widget.onCancel,
                child: const Text('Cancel edits'),
              ),
              OutlinedButton(
                onPressed: _apply,
                child: const Text('Apply edits'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
