import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lxbox/models/direction.dart';
import 'package:lxbox/widgets/sticky_hash_chip.dart';

void main() {
  test('choosing domain granularity preserves all unrelated components', () {
    final keys = {
      StickyHashKey.process,
      StickyHashKey.domain,
      StickyHashKey.destPort,
    };
    setStickyComponent(keys, StickyHashKey.registrableDomain, true);
    expect(keys, {
      StickyHashKey.process,
      StickyHashKey.registrableDomain,
      StickyHashKey.destPort,
    });
    setStickyComponent(keys, StickyHashKey.domain, true);
    expect(keys, {
      StickyHashKey.process,
      StickyHashKey.domain,
      StickyHashKey.destPort,
    });
  });

  for (final supported in [false, true]) {
    testWidgets('enabling base domain with core support = $supported', (
      tester,
    ) async {
      var probes = 0;
      bool? changed;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StickyHashChip(
              component: StickyHashKey.registrableDomain,
              selected: false,
              checkCore: () async {
                probes++;
                return supported;
              },
              onSelected: (value) => changed = value,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(FilterChip));
      await tester.pump();
      expect(probes, 1);
      expect(changed, supported ? true : null);
      expect(find.byType(SnackBar), supported ? findsNothing : findsOneWidget);
    });
  }

  testWidgets('can remove an imported key even on an unsupported core', (
    tester,
  ) async {
    bool? changed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StickyHashChip(
            component: StickyHashKey.registrableDomain,
            selected: true,
            checkCore: () => throw StateError('deselect must not probe'),
            onSelected: (value) => changed = value,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(FilterChip));
    await tester.pump();
    expect(changed, false);
  });
}
