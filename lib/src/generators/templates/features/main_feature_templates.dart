import '../../../models/project_config.dart';

/// Generates the main application screens: home, tab shell, notifications,
/// profile, and settings.
class MainFeatureTemplates {
  const MainFeatureTemplates._();

  // ── Home ────────────────────────────────────────────────────────

  static Map<String, String> home(ProjectConfig config) {
    // Inside the tab shell the shell owns navigation, so the standalone
    // drawer and notification action would be duplicates.
    final inShell = config.hasFeature('main_shell');
    final showNotificationAction =
        config.hasFeature('notifications') && !inShell;
    final showDrawer = !inShell;

    final imports = <String>[
      "import 'package:flutter/material.dart';",
      "import 'package:get/get.dart';",
      '',
      "import '../../../app/theme/app_dimensions.dart';",
      if (showNotificationAction)
        "import '../../../app/routes/app_routes.dart';",
      if (showDrawer) "import '../../../shared/components/app_drawer.dart';",
      "import '../controllers/home_controller.dart';",
      "import '../widgets/home_stat_card.dart';",
    ];

    final appBarActions = showNotificationAction
        ? '''
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => Get.toNamed<void>(AppRoutes.notifications),
          ),
        ],
'''
        : '';

    final drawer = showDrawer ? '      drawer: const AppDrawer(),\n' : '';

    return {
      'lib/features/home/bindings/home_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(HomeController.new);
  }
}
''',
      'lib/features/home/models/home_stat.dart': '''
import 'package:flutter/material.dart';

/// A single summary tile shown on the home screen.
class HomeStat {
  const HomeStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
}
''',
      'lib/features/home/controllers/home_controller.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/home_stat.dart';

class HomeController extends GetxController {
  final _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  final _stats = <HomeStat>[].obs;
  List<HomeStat> get stats => _stats;

  @override
  void onInit() {
    super.onInit();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    _isLoading.value = true;
    try {
      // TODO: Replace with a real request through your repository layer.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      _stats.assignAll(const [
        HomeStat(
          label: 'Active',
          value: '128',
          icon: Icons.trending_up,
          color: Colors.green,
        ),
        HomeStat(
          label: 'Pending',
          value: '12',
          icon: Icons.pending_actions_outlined,
          color: Colors.orange,
        ),
        HomeStat(
          label: 'Completed',
          value: '340',
          icon: Icons.check_circle_outline,
          color: Colors.blue,
        ),
        HomeStat(
          label: 'Issues',
          value: '3',
          icon: Icons.error_outline,
          color: Colors.red,
        ),
      ]);
    } finally {
      _isLoading.value = false;
    }
  }
}
''',
      'lib/features/home/views/home_view.dart': '''
${imports.join('\n')}

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
$appBarActions      ),
$drawer      body: RefreshIndicator(
        onRefresh: controller.loadDashboard,
        child: Obx(
          () => controller.isLoading && controller.stats.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : GridView.builder(
                  padding: const EdgeInsets.all(AppDimensions.spacingLg),
                  physics: const AlwaysScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: AppDimensions.spacingLg,
                    crossAxisSpacing: AppDimensions.spacingLg,
                    childAspectRatio: 1.3,
                  ),
                  itemCount: controller.stats.length,
                  itemBuilder: (context, index) =>
                      HomeStatCard(stat: controller.stats[index]),
                ),
        ),
      ),
    );
  }
}
''',
      'lib/features/home/widgets/home_stat_card.dart': '''
import 'package:flutter/material.dart';

import '../../../app/theme/app_dimensions.dart';
import '../models/home_stat.dart';

class HomeStatCard extends StatelessWidget {
  const HomeStatCard({super.key, required this.stat});

  final HomeStat stat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(AppDimensions.spacingSm),
              decoration: BoxDecoration(
                color: stat.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: Icon(stat.icon, color: stat.color),
            ),
            Text(
              stat.value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              stat.label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
''',
    };
  }

  // ── Bottom-navigation shell ─────────────────────────────────────

  static Map<String, String> mainShell(ProjectConfig config) {
    final tabs = config.tabFeatures;

    final viewImports = <String>{
      for (final feature in tabs) "import '../../../${feature.tab!.viewFile}';",
    }.toList()
      ..sort();
    final controllerImports = <String>{
      for (final feature in tabs)
        "import '../../../${feature.tab!.controllerFile}';",
    }.toList()
      ..sort();

    // The list literal is already `const`, so per-element `const` is
    // redundant and trips `unnecessary_const`.
    final pages =
        tabs.map((feature) => '    ${feature.tab!.view}(),').join('\n');

    final destinations = tabs
        .map(
          (feature) => '''
          NavigationDestination(
            icon: Icon(${feature.tab!.icon}),
            selectedIcon: Icon(${feature.tab!.selectedIcon}),
            label: '${feature.tab!.label}',
          ),''',
        )
        .join('\n');

    final registrations = tabs
        .map(
          (feature) => '    Get.lazyPut<${feature.tab!.controller}>('
              '${feature.tab!.controller}.new, fenix: true);',
        )
        .join('\n');

    return {
      'lib/features/main/bindings/main_binding.dart': '''
import 'package:get/get.dart';

${controllerImports.join('\n')}
import '../controllers/main_controller.dart';

/// Registers the shell controller plus every tab controller.
///
/// `fenix: true` keeps tab controllers recoverable after they are disposed,
/// so switching tabs never leaves a dangling `Get.find`.
class MainBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MainController>(MainController.new);
$registrations
  }
}
''',
      'lib/features/main/controllers/main_controller.dart': '''
import 'package:get/get.dart';

class MainController extends GetxController {
  final _currentIndex = 0.obs;
  int get currentIndex => _currentIndex.value;

  /// Number of tabs hosted by the shell.
  static const int tabCount = ${tabs.length};

  void changeTab(int index) {
    if (index < 0 || index >= tabCount) return;
    _currentIndex.value = index;
  }
}
''',
      'lib/features/main/views/main_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

${viewImports.join('\n')}
import '../controllers/main_controller.dart';

/// Bottom-navigation shell hosting the selected tab features.
class MainView extends GetView<MainController> {
  const MainView({super.key});

  static const List<Widget> _pages = [
$pages
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(
        () => IndexedStack(
          index: controller.currentIndex,
          children: _pages,
        ),
      ),
      bottomNavigationBar: Obx(
        () => NavigationBar(
          selectedIndex: controller.currentIndex,
          onDestinationSelected: controller.changeTab,
          destinations: const [
$destinations
          ],
        ),
      ),
    );
  }
}
''',
    };
  }

  // ── Notifications ───────────────────────────────────────────────

  static Map<String, String> notifications(ProjectConfig config) {
    return {
      'lib/features/notifications/bindings/notifications_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/notifications_controller.dart';

class NotificationsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<NotificationsController>(NotificationsController.new);
  }
}
''',
      'lib/features/notifications/models/app_notification.dart': '''
/// A single in-app notification.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.receivedAt,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime receivedAt;
  final bool isRead;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      receivedAt: receivedAt,
      isRead: isRead ?? this.isRead,
    );
  }
}
''',
      'lib/features/notifications/controllers/notifications_controller.dart':
          '''
import 'package:get/get.dart';

import '../models/app_notification.dart';

class NotificationsController extends GetxController {
  final _items = <AppNotification>[].obs;
  List<AppNotification> get items => _items;

  final _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  int get unreadCount => _items.where((item) => !item.isRead).length;

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    _isLoading.value = true;
    try {
      // TODO: Replace with a real request through your repository layer.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final now = DateTime.now();
      _items.assignAll([
        AppNotification(
          id: '1',
          title: 'Welcome aboard',
          body: 'Thanks for installing the app.',
          receivedAt: now.subtract(const Duration(minutes: 5)),
        ),
        AppNotification(
          id: '2',
          title: 'Profile incomplete',
          body: 'Add a photo so people recognise you.',
          receivedAt: now.subtract(const Duration(hours: 3)),
        ),
        AppNotification(
          id: '3',
          title: 'Weekly summary',
          body: 'Your activity report is ready.',
          receivedAt: now.subtract(const Duration(days: 1)),
          isRead: true,
        ),
      ]);
    } finally {
      _isLoading.value = false;
    }
  }

  void markAsRead(String id) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1 || _items[index].isRead) return;
    _items[index] = _items[index].copyWith(isRead: true);
  }

  void markAllAsRead() {
    _items.assignAll(
      _items.map((item) => item.copyWith(isRead: true)).toList(),
    );
  }
}
''',
      'lib/features/notifications/views/notifications_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/extensions/datetime_extensions.dart';
import '../controllers/notifications_controller.dart';

class NotificationsView extends GetView<NotificationsController> {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          Obx(
            () => TextButton(
              onPressed:
                  controller.unreadCount == 0 ? null : controller.markAllAsRead,
              child: const Text('Mark all read'),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.loadNotifications,
        child: Obx(() {
          if (controller.isLoading && controller.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.items.isEmpty) {
            return const _EmptyNotifications();
          }
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: controller.items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = controller.items[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: item.isRead
                      ? Theme.of(context).disabledColor.withValues(alpha: 0.1)
                      : Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.12),
                  child: Icon(
                    item.isRead
                        ? Icons.notifications_none
                        : Icons.notifications_active_outlined,
                    color: item.isRead
                        ? Theme.of(context).disabledColor
                        : Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: Text(
                  item.title,
                  style: TextStyle(
                    fontWeight:
                        item.isRead ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
                subtitle: Text(item.body),
                trailing: Text(
                  item.receivedAt.timeAgo,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () => controller.markAsRead(item.id),
              );
            },
          );
        }),
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        Icon(
          Icons.notifications_off_outlined,
          size: 64,
          color: Theme.of(context).disabledColor,
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            'You are all caught up',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}
''',
      'lib/features/notifications/widgets/.gitkeep': '',
    };
  }

  // ── Profile ─────────────────────────────────────────────────────

  static Map<String, String> profile(ProjectConfig config) {
    final logoutMethod = config.hasAuth
        ? '''

  Future<void> logout() async {
    final confirmed = await ConfirmDialog.show(
      context: Get.context!,
      title: 'Sign out',
      message: 'Are you sure you want to sign out?',
      confirmText: 'Sign out',
      isDanger: true,
    );
    if (!confirmed) return;

    await Get.find<AuthService>().clearSession();
    await Get.offAllNamed<void>(AppRoutes.${config.authRoute});
  }'''
        : '';

    final controllerImports = <String>[
      "import 'package:get/get.dart';",
      if (config.hasAuth) ...[
        '',
        "import '../../../app/routes/app_routes.dart';",
        "import '../../../core/services/auth_service.dart';",
        "import '../../../shared/dialogs/confirm_dialog.dart';",
      ],
    ];

    final logoutTile = config.hasAuth
        ? '''
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text(
                'Sign out',
                style: TextStyle(color: Colors.red),
              ),
              onTap: controller.logout,
            ),
'''
        : '';

    return {
      'lib/features/profile/bindings/profile_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/profile_controller.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProfileController>(ProfileController.new);
  }
}
''',
      'lib/features/profile/controllers/profile_controller.dart': '''
${controllerImports.join('\n')}

class ProfileController extends GetxController {
  final _name = 'Jane Doe'.obs;
  String get name => _name.value;

  final _email = 'jane.doe@example.com'.obs;
  String get email => _email.value;

  final _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  Future<void> loadProfile() async {
    _isLoading.value = true;
    try {
      // TODO: Replace with a real request through your repository layer.
      await Future<void>.delayed(const Duration(milliseconds: 300));
    } finally {
      _isLoading.value = false;
    }
  }

  void updateProfile({String? name, String? email}) {
    if (name != null) _name.value = name;
    if (email != null) _email.value = email;
    // TODO: Persist the change through your repository layer.
  }$logoutMethod
}
''',
      'lib/features/profile/views/profile_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_dimensions.dart';
import '../controllers/profile_controller.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Obx(
        () => ListView(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.spacingXl,
          ),
          children: [
            Center(
              child: CircleAvatar(
                radius: AppDimensions.avatarLg,
                backgroundColor:
                    theme.colorScheme.primary.withValues(alpha: 0.12),
                child: Icon(
                  Icons.person,
                  size: AppDimensions.iconLg,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingLg),
            Center(
              child: Text(
                controller.name,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Center(
              child: Text(
                controller.email,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingXxl),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Edit profile'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // TODO: Navigate to your edit-profile screen.
              },
            ),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Change password'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // TODO: Navigate to your change-password screen.
              },
            ),
$logoutTile          ],
        ),
      ),
    );
  }
}
''',
      'lib/features/profile/widgets/.gitkeep': '',
    };
  }

  // ── Settings ────────────────────────────────────────────────────

  static Map<String, String> settings(ProjectConfig config) {
    final hasTheme = config.hasAddOn('theme_switcher');
    final hasLocale = config.hasAddOn('localization');

    final imports = <String>[
      "import 'package:get/get.dart';",
      '',
      "import '../../../core/storage/local_storage.dart';",
      "import '../../../core/storage/storage_keys.dart';",
      if (hasTheme) "import '../../../core/services/theme_service.dart';",
      if (hasLocale)
        "import '../../../core/localization/localization_service.dart';",
    ];

    final themeMembers = hasTheme
        ? '''

  ThemeService get _theme => Get.find<ThemeService>();

  bool get isDarkMode => _theme.isDarkMode;

  Future<void> toggleDarkMode(bool value) => _theme.setDarkMode(value);'''
        : '';

    final localeMembers = hasLocale
        ? '''

  LocalizationService get _localization => Get.find<LocalizationService>();

  String get languageCode => _localization.languageCode;

  Future<void> changeLanguage(String code) =>
      _localization.changeLanguage(code);'''
        : '';

    final themeTile = hasTheme
        ? '''
            Obx(
              () => SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark mode'),
                value: controller.isDarkMode,
                onChanged: controller.toggleDarkMode,
              ),
            ),
'''
        : '';

    final localeTile = hasLocale
        ? '''
            Obx(
              () => ListTile(
                leading: const Icon(Icons.language_outlined),
                title: const Text('Language'),
                trailing: DropdownButton<String>(
                  value: controller.languageCode,
                  underline: const SizedBox.shrink(),
                  items: LocalizationService.supported
                      .map(
                        (locale) => DropdownMenuItem<String>(
                          value: locale.code,
                          child: Text(locale.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) controller.changeLanguage(value);
                  },
                ),
              ),
            ),
'''
        : '';

    final viewImports = <String>[
      "import 'package:flutter/material.dart';",
      "import 'package:get/get.dart';",
      '',
      if (hasLocale)
        "import '../../../core/localization/localization_service.dart';",
      "import '../controllers/settings_controller.dart';",
    ];

    return {
      'lib/features/settings/bindings/settings_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/settings_controller.dart';

class SettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SettingsController>(SettingsController.new);
  }
}
''',
      'lib/features/settings/controllers/settings_controller.dart': '''
${imports.join('\n')}

class SettingsController extends GetxController {
  LocalStorage get _storage => Get.find<LocalStorage>();

  final _pushEnabled = true.obs;
  bool get pushEnabled => _pushEnabled.value;

  @override
  void onInit() {
    super.onInit();
    _pushEnabled.value =
        _storage.read<bool>(StorageKeys.pushNotifications) ?? true;
  }

  Future<void> togglePush(bool value) async {
    _pushEnabled.value = value;
    await _storage.write(StorageKeys.pushNotifications, value);
    // TODO: Subscribe/unsubscribe from your push provider here.
  }$themeMembers$localeMembers
}
''',
      'lib/features/settings/views/settings_view.dart': '''
${viewImports.join('\n')}

class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          children: [
$themeTile$localeTile            Obx(
              () => SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: const Text('Push notifications'),
                value: controller.pushEnabled,
                onChanged: controller.togglePush,
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy policy'),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () {
                // TODO: Open your privacy policy.
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About'),
              subtitle: const Text('Version 1.0.0'),
              onTap: () {
                // TODO: Show your about dialog.
              },
            ),
          ],
        ),
      ),
    );
  }
}
''',
      'lib/features/settings/widgets/.gitkeep': '',
    };
  }
}
