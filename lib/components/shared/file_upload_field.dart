import 'dart:math' as math;

import 'package:flutter/material.dart';

class FileUploadField extends StatelessWidget {
  const FileUploadField({
    super.key,
    required this.label,
    required this.prompt,
    required this.onPick,
    this.filename,
  });

  final String label;
  final String prompt;
  final VoidCallback? onPick;
  final String? filename;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = theme.colorScheme.onSurface.withValues(alpha: 0.67);
    const radius = BorderRadius.all(Radius.circular(8));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        CustomPaint(
          foregroundPainter: _DashedOutline(
            theme.colorScheme.onSurface.withValues(alpha: 0.24),
          ),
          child: Material(
            color: theme.scaffoldBackgroundColor,
            borderRadius: radius,
            child: Semantics(
              button: true,
              child: InkWell(
                borderRadius: radius,
                onTap: onPick,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 72),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          filename == null
                              ? Icons.upload_outlined
                              : Icons.description_outlined,
                          size: 19,
                          color: tone,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                filename ?? prompt,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: tone,
                                ),
                              ),
                              if (filename != null)
                                Text(
                                  'Change file',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.outline,
                                  ),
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
          ),
        ),
      ],
    );
  }
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          const Radius.circular(8),
        ),
      );
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    for (final metric in outline.computeMetrics()) {
      for (var offset = 0.0; offset < metric.length; offset += 7) {
        canvas.drawPath(
          metric.extractPath(offset, math.min(offset + 4, metric.length)),
          stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedOutline oldDelegate) =>
      oldDelegate.color != color;
}
