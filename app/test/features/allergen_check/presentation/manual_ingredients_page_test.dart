import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/core/routing/app_routes.dart';
import 'package:nutriscan/features/home/presentation/pages/home_page.dart';

import '../../profile/fakes/fake_profile_repository.dart';

void main() {
  testWidgets('abre pela Home, limita a digitação e volta sem analisar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        routes: {
          ...AppRoutes.routes,
          AppRoutes.home: (_) => HomePage(repository: FakeProfileRepository()),
        },
      ),
    );
    await tester.tap(find.textContaining('Digitar ingredientes'));
    await tester.pumpAndSettle();
    final ingredients = find.byType(TextField).last;
    await tester.enterText(ingredients, 'a' * 1001);
    await tester.pump();
    expect(find.text('a' * 1000), findsOneWidget);
    expect(find.text('1000/1000'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });
}
