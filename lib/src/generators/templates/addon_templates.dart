import '../../models/project_config.dart';
import '../../utils/string_utils.dart';

/// Generates the files contributed by optional add-ons.
///
/// Each method is only invoked when its add-on was selected, so a project
/// never carries a service it did not ask for.
class AddOnTemplates {
  const AddOnTemplates._();

  static Map<String, String> generate({required ProjectConfig config}) {
    return {
      if (config.hasAddOn('theme_switcher')) ..._themeSwitcher(),
      if (config.hasAddOn('localization')) ..._localization(),
      if (config.hasAddOn('connectivity')) ..._connectivity(),
      if (config.hasAddOn('image_cache')) ..._imageCache(),
      if (config.hasAddOn('flavors')) ..._flavors(config),
      if (config.hasAddOn('tests')) ..._tests(config),
      if (config.hasAddOn('ci')) ..._ci(config),
      if (config.hasAddOn('docs')) ..._docs(config),
    };
  }

  // ── Theme switcher ──────────────────────────────────────────────

  static Map<String, String> _themeSwitcher() => {
        'lib/core/services/theme_service.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../storage/local_storage.dart';
import '../storage/storage_keys.dart';

/// Persists the user's theme choice and applies it at runtime.
///
/// Registered in `InitialBinding`; call [loadPersistedMode] before
/// `runApp` so the first frame already uses the stored theme.
class ThemeService extends GetxService {
  final _mode = ThemeMode.system.obs;
  ThemeMode get mode => _mode.value;

  /// Whether dark colours are currently in effect, resolving
  /// [ThemeMode.system] against the platform brightness.
  bool get isDarkMode =>
      mode == ThemeMode.dark ||
      (mode == ThemeMode.system && Get.isPlatformDarkMode);

  /// Reads the stored preference. Safe to call before `runApp`.
  ThemeService loadPersistedMode() {
    final stored = Get.find<LocalStorage>().read<String>(StorageKeys.themeMode);
    _mode.value = switch (stored) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };
    return this;
  }

  Future<void> setMode(ThemeMode value) async {
    _mode.value = value;
    Get.changeThemeMode(value);
    await Get.find<LocalStorage>().write(
      StorageKeys.themeMode,
      switch (value) {
        ThemeMode.dark => 'dark',
        ThemeMode.light => 'light',
        ThemeMode.system => 'system',
      },
    );
  }

  Future<void> setDarkMode(bool value) =>
      setMode(value ? ThemeMode.dark : ThemeMode.light);

  Future<void> toggle() => setDarkMode(!isDarkMode);
}
''',
      };

  // ── Localization ────────────────────────────────────────────────

  static Map<String, String> _localization() => {
        'lib/core/localization/translation_keys.dart': '''
/// Translation key constants.
///
/// Using constants instead of raw strings means a typo is a compile error
/// rather than a missing translation at runtime.
class TranslationKeys {
  TranslationKeys._();

  static const String appName = 'app_name';
  static const String signIn = 'sign_in';
  static const String signOut = 'sign_out';
  static const String email = 'email';
  static const String password = 'password';
  static const String home = 'home';
  static const String profile = 'profile';
  static const String settings = 'settings';
  static const String language = 'language';
  static const String darkMode = 'dark_mode';
  static const String retry = 'retry';
  static const String cancel = 'cancel';
  static const String save = 'save';
  static const String delete = 'delete';
  static const String noInternet = 'no_internet';
}
''',
        'lib/core/localization/app_translations.dart': '''
import 'package:get/get.dart';

import 'translation_keys.dart';

/// GetX translation table.
///
/// Use with `Text(TranslationKeys.signIn.tr)`.
class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
        'en_US': {
          TranslationKeys.appName: 'App',
          TranslationKeys.signIn: 'Sign In',
          TranslationKeys.signOut: 'Sign Out',
          TranslationKeys.email: 'Email',
          TranslationKeys.password: 'Password',
          TranslationKeys.home: 'Home',
          TranslationKeys.profile: 'Profile',
          TranslationKeys.settings: 'Settings',
          TranslationKeys.language: 'Language',
          TranslationKeys.darkMode: 'Dark mode',
          TranslationKeys.retry: 'Retry',
          TranslationKeys.cancel: 'Cancel',
          TranslationKeys.save: 'Save',
          TranslationKeys.delete: 'Delete',
          TranslationKeys.noInternet: 'No internet connection',
        },
        'ar_AE': {
          TranslationKeys.appName: 'التطبيق',
          TranslationKeys.signIn: 'تسجيل الدخول',
          TranslationKeys.signOut: 'تسجيل الخروج',
          TranslationKeys.email: 'البريد الإلكتروني',
          TranslationKeys.password: 'كلمة المرور',
          TranslationKeys.home: 'الرئيسية',
          TranslationKeys.profile: 'الملف الشخصي',
          TranslationKeys.settings: 'الإعدادات',
          TranslationKeys.language: 'اللغة',
          TranslationKeys.darkMode: 'الوضع الداكن',
          TranslationKeys.retry: 'إعادة المحاولة',
          TranslationKeys.cancel: 'إلغاء',
          TranslationKeys.save: 'حفظ',
          TranslationKeys.delete: 'حذف',
          TranslationKeys.noInternet: 'لا يوجد اتصال بالإنترنت',
        },
      };
}
''',
        'lib/core/localization/localization_service.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../storage/local_storage.dart';
import '../storage/storage_keys.dart';

/// A language the app ships translations for.
class AppLocale {
  const AppLocale({
    required this.code,
    required this.label,
    required this.locale,
    this.isRtl = false,
  });

  final String code;
  final String label;
  final Locale locale;
  final bool isRtl;
}

/// Persists and applies the selected language.
class LocalizationService extends GetxService {
  static const List<AppLocale> supported = [
    AppLocale(code: 'en', label: 'English', locale: Locale('en', 'US')),
    AppLocale(
      code: 'ar',
      label: 'العربية',
      locale: Locale('ar', 'AE'),
      isRtl: true,
    ),
  ];

  static const Locale fallbackLocale = Locale('en', 'US');

  final _languageCode = 'en'.obs;
  String get languageCode => _languageCode.value;

  AppLocale get current => supported.firstWhere(
        (item) => item.code == languageCode,
        orElse: () => supported.first,
      );

  Locale get locale => current.locale;

  /// Reads the stored preference. Safe to call before `runApp`.
  LocalizationService loadPersistedLanguage() {
    final stored = Get.find<LocalStorage>().read<String>(StorageKeys.locale);
    if (stored != null && supported.any((item) => item.code == stored)) {
      _languageCode.value = stored;
    } else {
      final deviceCode = Get.deviceLocale?.languageCode;
      if (supported.any((item) => item.code == deviceCode)) {
        _languageCode.value = deviceCode!;
      }
    }
    return this;
  }

  Future<void> changeLanguage(String code) async {
    if (!supported.any((item) => item.code == code)) return;
    _languageCode.value = code;
    await Get.updateLocale(locale);
    await Get.find<LocalStorage>().write(StorageKeys.locale, code);
  }
}
''',
      };

  // ── Connectivity ────────────────────────────────────────────────

  static Map<String, String> _connectivity() => {
        'lib/core/services/connectivity_service.dart': '''
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

/// Tracks connectivity for the whole app.
///
/// The `OfflineBanner` widget observes [isOnline]; anything else that needs
/// to react to going offline can do the same.
class ConnectivityService extends GetxService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  final _isOnline = true.obs;
  bool get isOnline => _isOnline.value;

  @override
  void onInit() {
    super.onInit();
    _refresh();
    _subscription = _connectivity.onConnectivityChanged.listen(_update);
  }

  Future<void> _refresh() async {
    _update(await _connectivity.checkConnectivity());
  }

  void _update(List<ConnectivityResult> results) {
    _isOnline.value =
        results.isNotEmpty && !results.contains(ConnectivityResult.none);
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
''',
        'lib/shared/widgets/offline_banner.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/connectivity_service.dart';

/// Wraps the app and shows a banner whenever the device is offline.
///
/// Installed via `GetMaterialApp.builder`, so every route gets it for free.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final service = Get.find<ConnectivityService>();

    return Material(
      color: Colors.transparent,
      child: Column(
        children: [
          Obx(
            () => AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: service.isOnline ? 0 : 32,
              color: Theme.of(context).colorScheme.error,
              alignment: Alignment.center,
              child: service.isOnline
                  ? const SizedBox.shrink()
                  : const Text(
                      'No internet connection',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
''',
      };

  // ── Cached images + shimmer ─────────────────────────────────────

  static Map<String, String> _imageCache() => {
        'lib/shared/widgets/shimmer_box.dart': '''
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../app/theme/app_colors.dart';

/// Rectangular shimmer placeholder used while content loads.
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = 8,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase,
      highlightColor: AppColors.shimmerHighlight,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.shimmerBase,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}
''',
        'lib/shared/widgets/app_network_image.dart': '''
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'shimmer_box.dart';

/// Cached remote image with a shimmer placeholder and an error fallback.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.fit = BoxFit.cover,
  });

  final String url;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, _) => ShimmerBox(
          width: width ?? double.infinity,
          height: height ?? 120,
          borderRadius: borderRadius,
        ),
        errorWidget: (context, _, __) => Container(
          width: width,
          height: height,
          color: Theme.of(context).disabledColor.withValues(alpha: 0.1),
          child: Icon(
            Icons.broken_image_outlined,
            color: Theme.of(context).disabledColor,
          ),
        ),
      ),
    );
  }
}
''',
      };

  // ── Flavors ─────────────────────────────────────────────────────

  static Map<String, String> _flavors(ProjectConfig config) {
    String entryPoint(String flavor) => '''
import 'bootstrap.dart';
import 'app/config/flavor.dart';

/// Entry point for the ${StringUtils.toTitleCase(flavor)} flavor.
///
/// Run with: flutter run -t lib/main_$flavor.dart
Future<void> main() => bootstrap(Flavor.$flavor);
''';

    return {
      'lib/main_dev.dart': entryPoint('dev'),
      'lib/main_staging.dart': entryPoint('staging'),
      'lib/main_prod.dart': entryPoint('prod'),
      '.vscode/launch.json': '''
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "${config.projectName} (dev)",
      "request": "launch",
      "type": "dart",
      "program": "lib/main_dev.dart",
      "args": ["--flavor", "dev"]
    },
    {
      "name": "${config.projectName} (staging)",
      "request": "launch",
      "type": "dart",
      "program": "lib/main_staging.dart",
      "args": ["--flavor", "staging"]
    },
    {
      "name": "${config.projectName} (prod)",
      "request": "launch",
      "type": "dart",
      "program": "lib/main_prod.dart",
      "flutterMode": "release",
      "args": ["--flavor", "prod"]
    }
  ]
}
''',
    };
  }

  // ── Tests ───────────────────────────────────────────────────────

  static Map<String, String> _tests(ProjectConfig config) {
    return {
      'test/core/validators/form_validators_test.dart': '''
import 'package:flutter_test/flutter_test.dart';
import 'package:${config.projectName}/core/validators/form_validators.dart';

void main() {
  group('FormValidators.email', () {
    test('rejects an empty value', () {
      expect(FormValidators.email(''), isNotNull);
    });

    test('rejects a malformed address', () {
      expect(FormValidators.email('not-an-email'), isNotNull);
    });

    test('accepts a well-formed address', () {
      expect(FormValidators.email('user@example.com'), isNull);
    });
  });

  group('FormValidators.password', () {
    test('rejects a short password', () {
      expect(FormValidators.password('123'), isNotNull);
    });

    test('accepts a long enough password', () {
      expect(FormValidators.password('sup3rSecret'), isNull);
    });
  });

  group('FormValidators.required', () {
    test('rejects an empty value', () {
      expect(FormValidators.required('', 'Title'), isNotNull);
    });

    test('accepts a non-empty value', () {
      expect(FormValidators.required('hello', 'Title'), isNull);
    });
  });
}
''',
      if (config.hasFeature('crud'))
        'test/features/items/item_repository_test.dart': '''
import 'package:flutter_test/flutter_test.dart';
import 'package:${config.projectName}/features/items/repositories/item_repository.dart';

import 'item_model_fixture.dart';

void main() {
  late ItemRepository repository;

  setUp(() => repository = ItemRepository());

  group('ItemRepository.fetchPage', () {
    test('returns at most pageSize items', () async {
      final page = await repository.fetchPage(page: 1, pageSize: 10);
      expect(page.length, equals(10));
    });

    test('returns an empty page past the end', () async {
      final page = await repository.fetchPage(page: 999, pageSize: 10);
      expect(page, isEmpty);
    });

    test('filters by query', () async {
      final page = await repository.fetchPage(
        page: 1,
        pageSize: 50,
        query: 'Item 1',
      );
      expect(page, isNotEmpty);
      expect(
        page.every((item) => item.title.toLowerCase().contains('item 1')),
        isTrue,
      );
    });
  });

  group('ItemRepository mutations', () {
    test('create adds an item', () async {
      final before = await repository.fetchPage(page: 1, pageSize: 100);
      await repository.create(
        ItemModelFixture.build(title: 'Brand new'),
      );
      final after = await repository.fetchPage(page: 1, pageSize: 100);
      expect(after.length, equals(before.length + 1));
    });

    test('delete removes an item', () async {
      await repository.delete('1');
      expect(await repository.fetchById('1'), isNull);
    });
  });
}
''',
      if (config.hasFeature('crud'))
        'test/features/items/item_list_controller_test.dart': '''
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';
import 'package:${config.projectName}/features/items/controllers/item_list_controller.dart';
import 'package:${config.projectName}/features/items/models/item_model.dart';
import 'package:${config.projectName}/features/items/repositories/item_repository.dart';

import 'item_model_fixture.dart';

class MockItemRepository extends Mock implements ItemRepository {}

/// Template for testing any controller: mock the repository, register it with
/// GetX, drive the controller, assert on its observable state.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockItemRepository repository;
  late ItemListController controller;

  Future<List<ItemModel>> Function() stubFetchPage() => () => repository
      .fetchPage(
        page: any(named: 'page'),
        pageSize: any(named: 'pageSize'),
        query: any(named: 'query'),
      );

  setUp(() {
    Get.testMode = true;
    repository = MockItemRepository();
    Get.put<ItemRepository>(repository);
    controller = ItemListController();
  });

  tearDown(() {
    controller.onClose();
    Get.reset();
  });

  test('refreshItems fills the list from the repository', () async {
    when(stubFetchPage()).thenAnswer(
      (_) async => [ItemModelFixture.build(title: 'From repository')],
    );

    await controller.refreshItems();

    expect(controller.items, hasLength(1));
    expect(controller.items.first.title, equals('From repository'));
    expect(controller.isLoading, isFalse);
  });

  test('a short page means there is nothing more to load', () async {
    when(stubFetchPage()).thenAnswer((_) async => [ItemModelFixture.build()]);

    await controller.refreshItems();

    expect(controller.hasMore, isFalse);
  });

  test('loadMore appends the next page', () async {
    when(stubFetchPage()).thenAnswer(
      (invocation) async => List.generate(
        20,
        (index) => ItemModelFixture.build(id: 'page-\$index'),
      ),
    );

    await controller.refreshItems();
    expect(controller.items, hasLength(20));

    await controller.loadMore();
    expect(controller.items, hasLength(40));
  });
}
''',
      if (config.hasFeature('crud'))
        'test/features/items/item_model_fixture.dart': '''
import 'package:${config.projectName}/features/items/models/item_model.dart';

/// Test fixture builder so tests are not coupled to the constructor shape.
class ItemModelFixture {
  const ItemModelFixture._();

  static ItemModel build({
    String id = 'fixture-1',
    String title = 'Fixture item',
    String description = 'Fixture description',
    bool isActive = true,
  }) {
    return ItemModel(
      id: id,
      title: title,
      description: description,
      createdAt: DateTime(2024),
      isActive: isActive,
    );
  }
}
''',
    };
  }

  // ── CI ──────────────────────────────────────────────────────────

  static Map<String, String> _ci(ProjectConfig config) => {
        '.github/workflows/ci.yaml': '''
name: CI

on:
  push:
    branches: [main]
  pull_request:

jobs:
  analyze-and-test:
    name: Analyze and test
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true

      - name: Install dependencies
        run: flutter pub get

      - name: Verify formatting
        run: dart format --output=none --set-exit-if-changed .

      - name: Analyze
        run: flutter analyze --fatal-infos

      - name: Run tests
        run: flutter test
''',
      };

  // ── Docs ────────────────────────────────────────────────────────

  static Map<String, String> _docs(ProjectConfig config) {
    final featureRows = config.features
        .map((feature) => '| `${feature.id}` | ${feature.title} | '
            '${feature.routes.map((r) => '`${r.path}`').join(', ')} |')
        .join('\n');

    final addOnRows = config.addOns
        .map((addOn) => '| `${addOn.id}` | ${addOn.description} |')
        .join('\n');

    final title = StringUtils.toTitleCase(config.projectName);

    return {
      'README.md': '''
# $title

${config.description}

Scaffolded with [flutter_archx](https://pub.dev/packages/flutter_archx).

## Getting started

```bash
flutter pub get
flutter run
```

## Included screens

| Id | Screen | Routes |
| --- | --- | --- |
$featureRows

## Included add-ons

| Id | What it gives you |
| --- | --- |
${addOnRows.isEmpty ? '| — | None selected |' : addOnRows}

## Project layout

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for what belongs in each
layer and where to add new code.
''',
      'docs/ARCHITECTURE.md': '''
# Architecture

$title follows Clean Architecture with GetX for state management, routing,
and dependency injection.

## Layers

| Layer | Path | Responsibility |
| --- | --- | --- |
| App | `lib/app/` | Routing, theming, flavors, global bindings |
| Core | `lib/core/` | Framework-agnostic utilities, networking, storage, services |
| Data | `lib/data/` | Models, remote/local data sources, repository implementations |
| Domain | `lib/domain/` | Entities, repository contracts, use cases |
| Features | `lib/features/` | One folder per screen module (binding, controller, view, widgets) |
| Shared | `lib/shared/` | Widgets, dialogs, and layouts reused across features |

## Anatomy of a feature

```
lib/features/<name>/
├── bindings/      # Registers the controller with GetX
├── controllers/   # State and behaviour (extends GetxController)
├── models/        # Feature-local data shapes
├── views/         # Screens (extends GetView<Controller>)
└── widgets/       # Widgets used only by this feature
```

## Adding a screen

1. Create the folder above under `lib/features/`.
2. Add a route constant to `lib/app/routes/app_routes.dart`.
3. Register the `GetPage` in `lib/app/routes/app_pages.dart`.

Both routing files were generated from the screens selected at creation
time, so they contain no dead routes.

## Where state lives

- **Ephemeral screen state** — `GetxController` in the feature folder.
- **App-wide state** — a `GetxService` registered in
  `lib/app/bindings/initial_binding.dart`. Services registered there are
  `permanent` and survive route changes.

## Networking

`lib/core/network/api_client.dart` wraps Dio and installs
`ApiInterceptor`, which attaches the access token and maps error responses
to the exception types in `lib/core/exceptions/`. Repositories should
depend on `ApiClient`, never on Dio directly.
''',
    };
  }
}
