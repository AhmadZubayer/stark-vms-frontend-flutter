import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';

class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          Text('StarkVMS v2: Advanced Fleet Management.', style: style),
          Text('Developed with Flutter Web and Spring Boot by', style: style),
          Link(
            uri: Uri.https('portfolio-ahmadzubayer.vercel.app', '/'),
            target: LinkTarget.blank,
            builder: (context, openLink) => TextButton(
              onPressed: openLink,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 24),
                padding: const EdgeInsets.symmetric(horizontal: 2),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: style?.copyWith(
                  decoration: TextDecoration.underline,
                ),
              ),
              child: const Text('Ahmad Zubayer'),
            ),
          ),
        ],
      ),
    );
  }
}
