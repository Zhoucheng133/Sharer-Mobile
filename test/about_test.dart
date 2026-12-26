import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharer_mobile/ui/about.dart';

void main() {
  testWidgets('About opens GitHub and licenses and closes on small screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => SharerAboutDialog(
                  version: '1.2.3',
                  onGitHub: () => opened = true,
                ),
              ),
              child: const Text('About'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('v1.2.3'), findsOneWidget);
    await tester.tap(find.text('GitHub'));
    expect(opened, isTrue);
    await tester.tap(find.text('Open source licenses'));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(SharerAboutDialog), findsNothing);
  });
}
