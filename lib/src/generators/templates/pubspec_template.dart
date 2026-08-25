/// Generates the `pubspec.yaml` content for the scaffolded Flutter project.
class PubspecTemplate {
  const PubspecTemplate._();

  /// Returns the pubspec.yaml content.
  static String generate({
    required String projectName,
    required String description,
    required String org,
  }) {
    return '''name: $projectName
description: $description
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: ">=3.5.0 <4.0.0"

dependencies:
  flutter:
    sdk: flutter

  # State Management & Routing
  get: ^4.6.6

  # Networking
  dio: ^5.7.0

  # Local Storage
  get_storage: ^2.1.1

  # Secure Storage
  flutter_secure_storage: ^9.2.2

  # Connectivity
  connectivity_plus: ^6.0.5

  # Logging
  logger: ^2.4.0

  # Internationalization
  intl: ^0.19.0

  # UI Utilities
  cached_network_image: ^3.4.1
  shimmer: ^3.0.0

  # Cupertino Icons
  cupertino_icons: ^1.0.8

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0

flutter:
  uses-material-design: true

  # assets:
  #   - assets/images/
  #   - assets/icons/
  #   - assets/fonts/

  # fonts:
  #   - family: Inter
  #     fonts:
  #       - asset: assets/fonts/Inter-Regular.ttf
  #       - asset: assets/fonts/Inter-Medium.ttf
  #         weight: 500
  #       - asset: assets/fonts/Inter-SemiBold.ttf
  #         weight: 600
  #       - asset: assets/fonts/Inter-Bold.ttf
  #         weight: 700
''';
  }
}
