import 'package:cbl/cbl.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendas_app/src/app.dart';
import 'package:vendas_app/src/dependencies.dart';
import 'package:vendas_app/src/features/settings/settings_viewmodel.dart';
import 'package:vendas_app/src/services/couchbase_service.dart';
import 'package:vendas_app/src/services/settings_service.dart';

class MockCouchbaseService extends Mock implements CouchbaseService {}

class MockAsyncDatabase extends Mock implements AsyncDatabase {}

class MockAsyncCollection extends Mock implements AsyncCollection {}

class MockQuery extends Mock implements AsyncQuery {}

class MockResultSet extends Mock implements ResultSet {}

void main() {
  setUpAll(() {
    registerFallbackValue('');
  });

  testWidgets('drawer shares and persists the app theme across navigation', (WidgetTester tester) async {
    final mockCouchbaseService = MockCouchbaseService();
    final mockDb = MockAsyncDatabase();
    final mockCol = MockAsyncCollection();
    final mockQuery = MockQuery();
    final mockResultSet = MockResultSet();

    when(() => mockCouchbaseService.database).thenReturn(mockDb);
    when(() => mockDb.createCollection(any())).thenAnswer((_) async => mockCol);
    when(() => mockDb.createQuery(any())).thenAnswer((_) async => mockQuery);
    when(() => mockQuery.execute()).thenAnswer((_) async => mockResultSet);
    when(() => mockResultSet.allResults()).thenAnswer((_) async => []);

    AppDependencies.couchbaseService = mockCouchbaseService;
    SharedPreferences.setMockInitialValues({});
    AppDependencies.settingsService = SettingsService(await SharedPreferences.getInstance());

    await tester.pumpWidget(const App());
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Vendas App'), findsOneWidget);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.light);

    final homeContext = tester.element(find.byType(Scaffold).first);
    final homeScaffold = tester.state<ScaffoldState>(find.byType(Scaffold).first);
    final settings = homeContext.read<SettingsViewModel>();
    homeScaffold.openDrawer();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
    expect((await SharedPreferences.getInstance()).getBool('isDarkMode'), isTrue);

    Navigator.of(homeContext).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    Navigator.of(homeContext).pushNamed('/clients');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final clientsContext = tester.element(find.text('Nenhum cliente cadastrado.'));
    expect(identical(clientsContext.read<SettingsViewModel>(), settings), isTrue);
    expect(Theme.of(clientsContext).brightness, Brightness.dark);

    Navigator.of(clientsContext).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(settings.isDarkMode, isTrue);

    homeScaffold.openDrawer();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.byType(SwitchListTile));
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.light);
    expect((await SharedPreferences.getInstance()).getBool('isDarkMode'), isFalse);
  });
}
