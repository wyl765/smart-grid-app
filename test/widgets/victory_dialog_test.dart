import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_grid_quest/widgets/victory_dialog.dart';

void main() {
  testWidgets('victory celebration renders particles, stars, and actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VictoryDialog(
            stars: 3,
            seconds: 68,
            hints: 0,
            onNext: () {},
            onMap: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byKey(const ValueKey('victory-particles')), findsOneWidget);
    expect(find.byKey(const ValueKey('victory-trophy')), findsOneWidget);
    expect(find.byKey(const ValueKey('victory-star-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('victory-star-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('victory-star-2')), findsOneWidget);
    expect(find.text('三星完美通关！'), findsOneWidget);
    expect(find.byKey(const ValueKey('victory-next')), findsOneWidget);
    expect(find.byKey(const ValueKey('victory-map')), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
