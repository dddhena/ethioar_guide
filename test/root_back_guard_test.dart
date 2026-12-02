import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ethioar_guide/widgets/root_back_guard.dart';

void main() {
  testWidgets('RootBackGuard blocks back pop on root dashboard and switches tab first', (tester) async {
    int currentTab = 2;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return RootBackGuard(
              onBackToHomeTab: () {
                if (currentTab != 0) {
                  setState(() => currentTab = 0);
                  return true;
                }
                return false;
              },
              child: Scaffold(
                body: Text('Tab $currentTab'),
              ),
            );
          },
        ),
      ),
    );

    expect(find.text('Tab 2'), findsOneWidget);

    // Simulate system/bottom Android back button via Navigator.maybePop
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    await nav.maybePop();
    await tester.pumpAndSettle();

    // Returned to Tab 0 without popping the dashboard or showing sign-out prompt
    expect(find.text('Tab 0'), findsOneWidget);
    expect(find.textContaining('Logout'), findsNothing);

    // Second back press on Tab 0: stays on Tab 0 and shows reminder instead of exiting/logging out
    await nav.maybePop();
    await tester.pump();

    expect(find.text('Tab 0'), findsOneWidget);
    expect(find.text('You are still signed in. Use the Logout button to sign out.'), findsOneWidget);
  });

  testWidgets('RootBackGuard allows normal back pop when route is not root', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const RootBackGuard(
                      child: Scaffold(body: Text('Inner Page')),
                    ),
                  ),
                );
              },
              child: const Text('Open Inner'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Inner'));
    await tester.pumpAndSettle();
    expect(find.text('Inner Page'), findsOneWidget);

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    await nav.maybePop();
    await tester.pumpAndSettle();

    expect(find.text('Inner Page'), findsNothing);
    expect(find.text('Open Inner'), findsOneWidget);
  });
}
