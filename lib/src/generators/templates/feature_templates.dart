import '../../models/project_config.dart';
import 'features/auth_feature_templates.dart';
import 'features/crud_feature_templates.dart';
import 'features/main_feature_templates.dart';
import 'features/startup_feature_templates.dart';

/// Generates the `features/` layer for exactly the screens that were selected.
///
/// Each entry maps a catalog feature id to the templates that implement it.
/// Adding a screen to `Catalog.features` means adding one line here.
class FeatureTemplates {
  const FeatureTemplates._();

  static Map<String, String> generate({required ProjectConfig config}) {
    return {
      if (config.hasFeature('splash'))
        ...StartupFeatureTemplates.splash(config),
      if (config.hasFeature('onboarding'))
        ...StartupFeatureTemplates.onboarding(config),
      if (config.hasFeature('login')) ...AuthFeatureTemplates.login(config),
      if (config.hasFeature('register'))
        ...AuthFeatureTemplates.register(config),
      if (config.hasFeature('forgot_password'))
        ...AuthFeatureTemplates.forgotPassword(config),
      if (config.hasFeature('home')) ...MainFeatureTemplates.home(config),
      if (config.hasFeature('main_shell'))
        ...MainFeatureTemplates.mainShell(config),
      if (config.hasFeature('notifications'))
        ...MainFeatureTemplates.notifications(config),
      if (config.hasFeature('profile')) ...MainFeatureTemplates.profile(config),
      if (config.hasFeature('settings'))
        ...MainFeatureTemplates.settings(config),
      if (config.hasFeature('crud')) ...CrudFeatureTemplates.generate(config),
    };
  }
}
