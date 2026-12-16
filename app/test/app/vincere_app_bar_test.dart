import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vincere_handball/app/navigation_leading.dart';
import 'package:vincere_handball/app/theme.dart';
import 'package:vincere_handball/app/vincere_app_bar.dart';
import 'package:vincere_handball/l10n/app_localizations.dart';

const _longTitle = 'Entrenamiento del equipo juvenil femenino contra el filial';
const _body = Key('body');

List<Widget> _actions(int count) => [
      for (var i = 0; i < count; i++) IconButton(key: Key('action-$i'), onPressed: () {}, icon: const Icon(Icons.star)),
    ];

Future<void> _pump(
  WidgetTester tester,
  Size size,
  VincereAppBar bar, {
  double textScale = 1,
  double top = 0,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: theme ?? AppTheme.vincere(),
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale), padding: EdgeInsets.only(top: top)),
      child: child!,
    ),
    home: DefaultTabController(
      length: 2,
      child: Scaffold(appBar: bar, body: const SizedBox.expand(key: _body)),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('phone with large text and four actions: two rows, no overflow, 48 dp targets', (tester) async {
    await _pump(tester, const Size(360, 640),
        VincereAppBar(title: const Text(_longTitle), actions: _actions(4)), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byKey(_body)).dy, 56 + 48);
    final name = tester.getRect(find.text(VincereAppBar.brandName));
    expect(name.center.dy, lessThan(56));
    expect(name.right, lessThanOrEqualTo(360));
    expect(tester.getCenter(find.text(_longTitle)).dy, greaterThan(56));
    expect(find.byTooltip(_longTitle), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      final size = tester.getSize(find.byKey(Key('action-$i')));
      expect((size.width >= 48, size.height >= 48), (true, true), reason: '$size');
      expect(tester.getRect(find.byKey(Key('action-$i'))).right, lessThanOrEqualTo(360));
    }
    for (final icon in [Icons.arrow_back, Icons.menu]) {
      final size = tester.getSize(find.ancestor(of: find.byIcon(icon), matching: find.byType(IconButton)));
      expect((size.width >= 48, size.height >= 48), (true, true), reason: '$size');
    }
  });

  for (final size in const [Size(320, 640), Size(600, 800), Size(1280, 800), Size(740, 360)]) {
    testWidgets('no overflow at $size', (tester) async {
      await _pump(tester, size, VincereAppBar(title: const Text(_longTitle), actions: _actions(3)), textScale: 2);
      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(find.byKey(_body)).dy, size.width < 600 ? 104 : 56);
      expect(find.byType(VincereNavigationLeading), findsOneWidget);
      expect(find.text(VincereAppBar.brandName), findsOneWidget);
    });
  }

  testWidgets('without title nor actions there is one row; bottom goes below it', (tester) async {
    await _pump(tester, const Size(360, 640), const VincereAppBar());
    expect(tester.getTopLeft(find.byKey(_body)).dy, 56);
    await _pump(
      tester,
      const Size(360, 640),
      const VincereAppBar(title: Text('T'), bottom: TabBar(tabs: [Tab(text: 'A'), Tab(text: 'B')])),
      top: 24,
    );
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byKey(_body)).dy, 24 + 56 + 48 + 48);
    expect(tester.getTopLeft(find.byType(TabBar)).dy, 24 + 56 + 48);
  });

  testWidgets('markOnly and none use a single row; a custom leading replaces the navigation', (tester) async {
    await _pump(tester, const Size(360, 640),
        VincereAppBar(title: const Text('Editor'), actions: _actions(1), brand: BrandMode.markOnly, toolbarHeight: 44));
    expect(tester.getTopLeft(find.byKey(_body)).dy, 44);
    expect(find.text(VincereAppBar.brandName), findsNothing);
    expect(find.byType(Image), findsOneWidget);

    await _pump(tester, const Size(360, 640),
        const VincereAppBar(title: Text('Presentación'), brand: BrandMode.none, leading: BackButton()));
    expect(tester.getTopLeft(find.byKey(_body)).dy, 56);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(VincereNavigationLeading), findsNothing);
    expect(find.byType(BackButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders in the three appearances', (tester) async {
    for (final theme in [AppTheme.light(), AppTheme.dark(), AppTheme.vincere()]) {
      await _pump(tester, const Size(360, 640), const VincereAppBar(title: Text('Equipos')), theme: theme);
      expect(tester.takeException(), isNull);
    }
  });
}
