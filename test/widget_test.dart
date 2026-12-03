import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kuisp8/main.dart';

void main() {
  testWidgets('TabBar and bottom navigation stay in sync', (tester) async {
    await tester.pumpWidget(const KuisApp());

    expect(find.text('Kuis Kelompok 4 Pertanian'), findsOneWidget);
    expect(find.byKey(const ValueKey('kamera-page')), findsOneWidget);

    await tester.tap(find.text('Lokasi').first);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('lokasi-page')), findsOneWidget);
    expect(
      tester
          .widget<BottomNavigationBar>(
            find.byKey(const ValueKey('bottom-navigation-bar')),
          )
          .currentIndex,
      1,
    );
    
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('bottom-navigation-bar')),
        matching: find.text('Mikrophone'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('mikrophone-page')), findsOneWidget);
    expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 2);
  });
}
