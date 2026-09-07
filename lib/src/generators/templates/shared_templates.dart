import '../../models/project_config.dart';

/// Generates all files for the shared/ layer.
class SharedTemplates {
  const SharedTemplates._();

  static Map<String, String> generate({required ProjectConfig config}) {
    return {
      'lib/shared/widgets/app_button.dart': _appButton(),
      'lib/shared/widgets/app_text_field.dart': _appTextField(),
      'lib/shared/widgets/loading_indicator.dart': _loadingIndicator(),
      // The drawer is only useful when the app is not tab-driven.
      if (!config.hasFeature('main_shell'))
        'lib/shared/components/app_drawer.dart': _appDrawer(config),
      'lib/shared/dialogs/confirm_dialog.dart': _confirmDialog(),
      'lib/shared/dialogs/error_dialog.dart': _errorDialog(),
      'lib/shared/layouts/responsive_layout.dart': _responsiveLayout(),
    };
  }

  static String _appButton() => '''
import 'package:flutter/material.dart';

/// Reusable primary button widget with loading state support.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.isOutlined = false,
    this.icon,
    this.width,
    this.height = 52,
    this.borderRadius = 12,
  });

  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isOutlined;
  final IconData? icon;
  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The filled variant spins on top of the primary color, the outlined one
    // on the scaffold.
    final spinnerColor = isOutlined ? scheme.primary : scheme.onPrimary;

    final child = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(spinnerColor),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Text(text),
            ],
          );

    if (isOutlined) {
      return SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
          child: child,
        ),
      );
    }

    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        child: child,
      ),
    );
  }
}
''';

  static String _appTextField() => '''
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reusable text field widget with consistent styling.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.obscureText = false,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.inputFormatters,
    this.enabled = true,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final bool autofocus;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      onChanged: onChanged,
      obscureText: obscureText,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      enabled: enabled,
      autofocus: autofocus,
      textCapitalization: textCapitalization,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
        suffixIcon: suffixIcon,
      ),
    );
  }
}
''';

  static String _loadingIndicator() => '''
import 'package:flutter/material.dart';

/// Reusable loading indicator with optional message.
class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key, this.message, this.size = 40});

  final String? message;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: size,
            width: size,
            child: const CircularProgressIndicator(strokeWidth: 3),
          ),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(message!, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}
''';

  /// Drawer entries, keyed by feature id, in display order.
  static const Map<String, ({String label, String icon, String route})>
      _drawerEntries = {
    'home': (label: 'Home', icon: 'Icons.home_outlined', route: 'home'),
    'notifications': (
      label: 'Notifications',
      icon: 'Icons.notifications_outlined',
      route: 'notifications',
    ),
    'crud': (label: 'Items', icon: 'Icons.list_alt_outlined', route: 'items'),
    'profile': (
      label: 'Profile',
      icon: 'Icons.person_outline',
      route: 'profile',
    ),
    'settings': (
      label: 'Settings',
      icon: 'Icons.settings_outlined',
      route: 'settings',
    ),
  };

  static String _appDrawer(ProjectConfig config) {
    final tiles = _drawerEntries.entries
        .where((entry) => config.hasFeature(entry.key))
        .map(
          (entry) => '''
          ListTile(
            leading: const Icon(${entry.value.icon}),
            title: const Text('${entry.value.label}'),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed<void>(AppRoutes.${entry.value.route});
            },
          ),''',
        )
        .join('\n');

    final logoutTile = config.hasAuth
        ? '''
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => _signOut(context),
          ),'''
        : '';

    final logoutMethod = config.hasAuth
        ? '''

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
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

    final imports = <String>[
      "import 'package:flutter/material.dart';",
      "import 'package:get/get.dart';",
      '',
      "import '../../app/routes/app_routes.dart';",
      if (config.hasAuth) ...[
        "import '../../core/services/auth_service.dart';",
        "import '../dialogs/confirm_dialog.dart';",
      ],
    ];

    return '''
${imports.join('\n')}

/// Application drawer, built from the screens this project actually has.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: theme.colorScheme.primary),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const CircleAvatar(
                  radius: 30,
                  child: Icon(Icons.person, size: 30),
                ),
                const SizedBox(height: 12),
                // TODO: Bind these to your signed-in user.
                Text(
                  'User Name',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
                Text(
                  'user@example.com',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimary.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
$tiles
$logoutTile
        ],
      ),
    );
  }$logoutMethod
}
''';
  }

  static String _confirmDialog() => '''
import 'package:flutter/material.dart';

/// Reusable confirmation dialog.
class ConfirmDialog {
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDanger = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(cancelText)),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: isDanger ? ElevatedButton.styleFrom(backgroundColor: Colors.red) : null,
            child: Text(confirmText),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
''';

  static String _errorDialog() => '''
import 'package:flutter/material.dart';

/// Reusable error dialog.
class ErrorDialog {
  static Future<void> show({
    required BuildContext context,
    required String title,
    required String message,
    String buttonText = 'OK',
  }) {
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(message),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(buttonText)),
        ],
      ),
    );
  }
}
''';

  static String _responsiveLayout() => '''
import 'package:flutter/material.dart';

/// Responsive layout builder that adapts to screen size.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;

  static const double mobileBreakpoint = 480;
  static const double tabletBreakpoint = 768;
  static const double desktopBreakpoint = 1200;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tabletBreakpoint;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= tabletBreakpoint && width < desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= desktopBreakpoint && desktop != null) {
          return desktop!;
        }
        if (constraints.maxWidth >= tabletBreakpoint && tablet != null) {
          return tablet!;
        }
        return mobile;
      },
    );
  }
}
''';
}
