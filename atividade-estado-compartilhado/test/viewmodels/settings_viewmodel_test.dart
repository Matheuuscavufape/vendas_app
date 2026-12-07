import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendas_app/src/features/settings/settings_viewmodel.dart';
import 'package:vendas_app/src/services/settings_service.dart';

class MockSettingsService extends Mock implements SettingsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SettingsViewModel> createViewModel() async {
    return SettingsViewModel(
      SettingsService(await SharedPreferences.getInstance()),
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('starts in light mode without a saved preference', () async {
    final viewModel = await createViewModel();
    addTearDown(viewModel.dispose);

    expect(viewModel.isDarkMode, isFalse);
  });

  test('restores the saved dark theme', () async {
    SharedPreferences.setMockInitialValues({'isDarkMode': true});
    final viewModel = await createViewModel();
    addTearDown(viewModel.dispose);

    expect(viewModel.isDarkMode, isTrue);
  });

  test('notifies immediately and persists both theme choices across restarts', () async {
    final viewModel = await createViewModel();
    addTearDown(viewModel.dispose);
    var notifications = 0;
    viewModel.addListener(() => notifications++);

    final save = viewModel.setDarkMode(true);
    expect(viewModel.isDarkMode, isTrue);
    expect(notifications, 1);
    await save;

    final darkRestart = await createViewModel();
    addTearDown(darkRestart.dispose);
    expect(darkRestart.isDarkMode, isTrue);

    await viewModel.setDarkMode(false);
    expect(notifications, 2);

    final lightRestart = await createViewModel();
    addTearDown(lightRestart.dispose);
    expect(lightRestart.isDarkMode, isFalse);
    expect((await SharedPreferences.getInstance()).getBool('isDarkMode'), isFalse);
  });

  test('does not notify again when the theme is unchanged', () async {
    final viewModel = await createViewModel();
    addTearDown(viewModel.dispose);
    var notifications = 0;
    viewModel.addListener(() => notifications++);

    await viewModel.setDarkMode(false);

    expect(notifications, 0);
  });

  test('keeps the in-memory theme and reports a persistence failure', () async {
    final service = MockSettingsService();
    when(() => service.isDarkMode).thenReturn(false);
    when(() => service.saveDarkMode(true)).thenThrow(StateError('Storage unavailable'));
    final viewModel = SettingsViewModel(service);
    addTearDown(viewModel.dispose);

    await expectLater(viewModel.setDarkMode(true), throwsStateError);

    expect(viewModel.isDarkMode, isTrue);
  });
}
