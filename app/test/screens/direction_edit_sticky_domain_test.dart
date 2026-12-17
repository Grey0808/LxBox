import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lxbox/models/direction.dart';
import 'package:lxbox/screens/direction_edit_screen.dart';
import 'package:lxbox/vpn/platform_channels.dart';

void main() {
  testWidgets(
    'a supported core lets the Directions editor save process + site',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 5000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const channel = MethodChannel(PlatformChannels.methods);
      final messenger = tester.binding.defaultBinaryMessenger;
      var probes = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'checkConfig');
        final cfg = jsonDecode(call.arguments['config'] as String) as Map;
        final pool = (cfg['outbounds'] as List).last as Map;
        expect((pool['balancer'] as Map)['sticky_hash'], [
          'registrable_domain',
        ]);
        probes++;
        return {'ok': true, 'error': ''};
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      DirectionEditResult? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: TextButton(
                  child: const Text('Edit'),
                  onPressed: () async {
                    result = await Navigator.push<DirectionEditResult>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DirectionEditScreen(
                          initial: const Direction(
                            tag: 'vpn-1',
                            label: 'Site pool',
                            auto: DirectionAuto(mode: UrltestMode.balancer),
                          ),
                          canDelete: false,
                          nodePool: Future.value(const ['A', 'B']),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(probes, 0);
      await tester.tap(find.text('Base domain (eTLD+1)'));
      await tester.pumpAndSettle();
      expect(probes, 1);
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();
      expect(result!.saved!.auto!.stickyHash, [
        StickyHashKey.process,
        StickyHashKey.registrableDomain,
      ]);
    },
  );
}
