import 'package:flutter_archx/src/config/catalog.dart';
import 'package:test/test.dart';

void main() {
  group('Catalog integrity', () {
    test('feature ids are unique', () {
      final ids = Catalog.features.map((feature) => feature.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('add-on ids are unique', () {
      final ids = Catalog.addOns.map((addOn) => addOn.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('route names are unique across all features', () {
      final names = Catalog.features
          .expand((feature) => feature.routes)
          .map((route) => route.name)
          .toList();
      expect(names.toSet(), hasLength(names.length));
    });

    test('route paths are unique across all features', () {
      final paths = Catalog.features
          .expand((feature) => feature.routes)
          .map((route) => route.path)
          .toList();
      expect(paths.toSet(), hasLength(paths.length));
    });

    test('every dependsOn entry names a real feature', () {
      for (final feature in Catalog.features) {
        for (final dependency in feature.dependsOn) {
          expect(
            Catalog.featureById(dependency),
            isNotNull,
            reason: '${feature.id} depends on unknown feature "$dependency"',
          );
        }
      }
    });

    test('every preset references real features and add-ons', () {
      for (final preset in Catalog.presets) {
        for (final id in preset.featureIds) {
          expect(
            Catalog.featureById(id),
            isNotNull,
            reason: 'preset ${preset.id} references unknown feature "$id"',
          );
        }
        for (final id in preset.addOnIds) {
          expect(
            Catalog.addOnById(id),
            isNotNull,
            reason: 'preset ${preset.id} references unknown add-on "$id"',
          );
        }
      }
    });

    test('every preset selection is already dependency-complete', () {
      for (final preset in Catalog.presets) {
        for (final id in preset.featureIds) {
          final feature = Catalog.featureById(id)!;
          for (final dependency in feature.dependsOn) {
            expect(
              preset.featureIds,
              contains(dependency),
              reason: 'preset ${preset.id} selects "$id" without '
                  'its dependency "$dependency"',
            );
          }
        }
      }
    });

    test('the enterprise preset selects everything', () {
      expect(
        Catalog.enterprise.featureIds,
        equals(Catalog.features.map((feature) => feature.id).toSet()),
      );
      expect(
        Catalog.enterprise.addOnIds,
        equals(Catalog.addOns.map((addOn) => addOn.id).toSet()),
      );
    });

    test('only the custom preset is marked custom', () {
      expect(Catalog.custom.isCustom, isTrue);
      expect(
        Catalog.presets.where((preset) => preset.isCustom),
        hasLength(1),
      );
    });

    test('tab features declare distinct tab orders', () {
      final orders = Catalog.features
          .where((feature) => feature.tab != null)
          .map((feature) => feature.tab!.order)
          .toList();
      expect(orders, isNotEmpty);
      expect(orders.toSet(), hasLength(orders.length));
    });
  });
}
