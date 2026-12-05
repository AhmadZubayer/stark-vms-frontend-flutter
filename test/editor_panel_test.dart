import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stark_vms_frontend/components/shared/file_upload_field.dart';
import 'package:stark_vms_frontend/components/shared/record_editor.dart';
import 'package:stark_vms_frontend/theme/app_theme.dart';

void main() {
  testWidgets('desktop editor slides in from the right at 45% width', (
    tester,
  ) async {
    await _open(tester, const Size(1440, 900));
    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 85));
    final panel = find.byKey(const ValueKey('editor-panel'));
    expect(tester.getTopLeft(panel).dx, greaterThan(792));
    await tester.pumpAndSettle();

    final rect = tester.getRect(panel);
    expect(rect.left, closeTo(784.3, .1));
    expect(rect.top, 14);
    expect(rect.width, closeTo(641.7, .1));
    expect(rect.height, 872);
    final label = find.text('Name');
    final date = find.text('Service date');
    expect(tester.getTopLeft(label).dy, tester.getTopLeft(date).dy);
    expect(
      tester.getTopLeft(find.byTooltip('Close panel')).dx,
      greaterThan(tester.getTopLeft(find.text('Add record')).dx),
    );

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    await tester.tap(find.byTooltip('Close panel'));
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
  });

  testWidgets('mobile editor rises over the navbar at 90% height', (
    tester,
  ) async {
    String? saved;
    await _open(tester, const Size(390, 844), onSaved: (name) => saved = name);
    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 85));
    final panel = find.byKey(const ValueKey('editor-panel'));
    expect(tester.getTopLeft(panel).dy, greaterThan(84.4));
    await tester.pumpAndSettle();

    final rect = tester.getRect(panel);
    expect(rect.width, 390);
    expect(rect.height, closeTo(844 * 0.90, 0.1));
    expect(rect.bottom, closeTo(844, 0.1));
    expect(
      tester.getTopLeft(find.text('Service date')).dy,
      greaterThan(tester.getTopLeft(find.text('Name')).dy),
    );
    expect(find.text('Bottom navbar').hitTestable(), findsNothing);

    await tester.tap(find.text('Choose a PDF'));
    await tester.pumpAndSettle();
    expect(find.text('sample.pdf'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Workshop');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, 'Workshop');
    expect(find.text('Changes saved.'), findsOneWidget);
  });
}

Future<void> _open(
  WidgetTester tester,
  Size viewport, {
  ValueChanged<String>? onSaved,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = viewport;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        bottomNavigationBar: TextButton(
          onPressed: () {},
          child: const Text('Bottom navbar'),
        ),
        body: Builder(
          builder: (context) => TextButton(
            child: const Text('Add'),
            onPressed: () async {
              await editRecord(
                context,
                title: 'Add record',
                fields: const [
                  EditField('name', 'Name', required: true),
                  EditField('date', 'Service date', kind: EditKind.date),
                ],
                tools: (context, apply, selection) {
                  String? file;
                  return StatefulBuilder(
                    builder: (context, setState) => FileUploadField(
                      label: 'Document',
                      prompt: 'Choose a PDF',
                      filename: file,
                      onPick: () => setState(() => file = 'sample.pdf'),
                    ),
                  );
                },
                save: (record) async => onSaved?.call(record['name'] as String),
              );
            },
          ),
        ),
      ),
    ),
  );
}
