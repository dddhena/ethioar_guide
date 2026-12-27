import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ethioar_guide/pages/admin/admin_dashboard.dart';
import 'package:ethioar_guide/theme/ethio_theme.dart';
import 'package:ethioar_guide/widgets/admin/admin_charts.dart';

void main() {
  group('AdminDashboard UI & responsiveness', () {
    testWidgets('renders desktop command center with charts, KPIs, and dark toggle',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildEthioTheme().copyWith(splashFactory: InkRipple.splashFactory),
          home: const AdminDashboard(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Admin Command Center'), findsOneWidget);
      expect(find.text('Emergency SOS Monitor'), findsOneWidget);
      expect(find.text('Total Users'), findsOneWidget);
      expect(find.text('Service Providers'), findsWidgets);
      expect(find.text('Entrance Revenue'), findsOneWidget);
      expect(find.text('AR Landmarks'), findsOneWidget);
      expect(find.byType(AdminPlatformOverviewChart), findsOneWidget);
      expect(find.byType(AdminBookingsDonutChart), findsOneWidget);
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('System Pulse'), findsOneWidget);

      // Navigate to Reports & Analytics via sidebar
      await tester.tap(find.text('Reports & Analytics'));
      await tester.pump();
      expect(find.text('Platform growth, revenue, and role distribution'), findsOneWidget);
      expect(find.byType(AdminPlatformOverviewChart), findsOneWidget);

      // Toggle Dark / Light mode
      await tester.tap(find.text('Dark'));
      await tester.pump();
      expect(find.text('Light'), findsOneWidget);
    });

    testWidgets('renders mobile AdminDashboard layout without overflow', (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildEthioTheme().copyWith(splashFactory: InkRipple.splashFactory),
          home: const AdminDashboard(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Admin Command Center'), findsOneWidget);
      expect(find.text('Open Live SOS Monitor'), findsOneWidget);
      expect(find.text('Total Users'), findsOneWidget);
    });
  });
}
