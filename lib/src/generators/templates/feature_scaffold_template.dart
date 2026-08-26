import '../../models/feature.dart';
import '../../utils/string_utils.dart';

/// Generates a brand-new feature folder inside an existing project.
///
/// Used by `flutter-arch add feature <name>`. The shape matches what
/// `create` produces, so added screens are indistinguishable from generated
/// ones.
class FeatureScaffoldTemplate {
  const FeatureScaffoldTemplate._();

  /// The route this scaffold registers.
  static FeatureRoute routeFor(String featureName) {
    final className = StringUtils.toPascalCase(featureName);
    return FeatureRoute(
      name: StringUtils.toCamelCase(featureName),
      path: '/${featureName.replaceAll('_', '-')}',
      view: '${className}View',
      viewFile: 'features/$featureName/views/${featureName}_view.dart',
      binding: '${className}Binding',
      bindingFile: 'features/$featureName/bindings/${featureName}_binding.dart',
    );
  }

  /// Returns the feature's files as {path relative to project root: content}.
  static Map<String, String> generate({required String featureName}) {
    final className = StringUtils.toPascalCase(featureName);
    final title = StringUtils.toTitleCase(featureName);
    final dir = 'lib/features/$featureName';

    return {
      '$dir/bindings/${featureName}_binding.dart': '''
import 'package:get/get.dart';

import '../controllers/${featureName}_controller.dart';

class ${className}Binding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<${className}Controller>(${className}Controller.new);
  }
}
''',
      '$dir/controllers/${featureName}_controller.dart': '''
import 'package:get/get.dart';

class ${className}Controller extends GetxController {
  final _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    _isLoading.value = true;
    try {
      // TODO: Load $title data through your repository layer.
      await Future<void>.delayed(const Duration(milliseconds: 300));
    } catch (error) {
      Get.snackbar(
        'Could not load $title',
        '\$error',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      _isLoading.value = false;
    }
  }
}
''',
      '$dir/views/${featureName}_view.dart': '''
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/${featureName}_controller.dart';

class ${className}View extends GetView<${className}Controller> {
  const ${className}View({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('$title')),
      body: RefreshIndicator(
        onRefresh: controller.load,
        child: Obx(
          () => controller.isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    // TODO: Build the $title screen.
                    Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('$title')),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
''',
      '$dir/models/.gitkeep': '',
      '$dir/widgets/.gitkeep': '',
    };
  }
}
