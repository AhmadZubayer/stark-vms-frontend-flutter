import 'package:flutter/material.dart';

import 'editor_panel.dart';

class DetailAction {
  const DetailAction(
    this.label,
    this.run, {
    this.primary = false,
    this.destructive = false,
  });
  final String label;
  final Future<void> Function(BuildContext) run;
  final bool primary;
  final bool destructive;
}

class RecordDetailsPanel extends StatefulWidget {
  const RecordDetailsPanel({
    super.key,
    required this.title,
    required this.child,
    required this.actions,
    this.subtitle,
    this.status,
    this.tabs,
  });

  final String title;
  final Widget child;
  final List<DetailAction> actions;
  final String? subtitle;
  final Widget? status;
  final Widget? tabs;

  @override
  State<RecordDetailsPanel> createState() => _RecordDetailsPanelState();
}

class _RecordDetailsPanelState extends State<RecordDetailsPanel> {
  bool _busy = false;
  String? _error;

  Future<void> _run(DetailAction action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action.run(context);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return EditorPanel(
      title: widget.title,
      subtitle: widget.subtitle,
      status: widget.status,
      tabs: widget.tabs,
      canClose: !_busy,
      actions: [
        if (_error case final error?)
          Semantics(
            liveRegion: true,
            child: Text(error, style: TextStyle(color: scheme.error)),
          ),
        for (final action in widget.actions) _button(action, scheme),
      ],
      child: widget.child,
    );
  }

  Widget _button(DetailAction action, ColorScheme scheme) {
    final VoidCallback? press = _busy ? null : () => _run(action);
    final label = Text(action.label);
    if (action.destructive) {
      return TextButton(
        onPressed: press,
        style: TextButton.styleFrom(foregroundColor: scheme.error),
        child: label,
      );
    }
    if (action.primary) return FilledButton(onPressed: press, child: label);
    return OutlinedButton(onPressed: press, child: label);
  }
}

class RecordDetails extends StatelessWidget {
  const RecordDetails(this.fields, {super.key});
  final Map<String, Object?> fields;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 400;
        final width = wide
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final entry in fields.entries)
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.key, style: style),
                    const SizedBox(height: 3),
                    if (entry.value case final Widget value)
                      value
                    else
                      SelectableText(
                        entry.value?.toString().isNotEmpty == true
                            ? entry.value.toString()
                            : '—',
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
