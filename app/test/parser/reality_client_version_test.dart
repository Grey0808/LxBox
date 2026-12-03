import 'package:flutter_test/flutter_test.dart';
import 'package:lxbox/models/node_spec.dart';
import 'package:lxbox/models/node_warning.dart';
import 'package:lxbox/models/singbox_entry.dart';
import 'package:lxbox/models/template_vars.dart';
import 'package:lxbox/services/builder/core_chain_capability.dart';
import 'package:lxbox/services/builder/registry_gate.dart';
import 'package:lxbox/services/parser/singbox_config.dart';

import '../contract_paths.dart';

const _validPbk = 'AwoRGB8mLTQ7QklQV15lbHN6gYiPlp2kq7K5wMfO1dw';

Map<String, dynamic> _vlessEntry(Map<String, dynamic> reality) => {
      'type': 'vless',
      'tag': 'sota-rcv',
      'server': 'example.org',
      'server_port': 443,
      'uuid': '0aa41f0a-6d92-4f74-8b13-4d0d5b6cbb6c',
      'tls': {
        'enabled': true,
        'server_name': 'example.org',
        'utls': {'enabled': true, 'fingerprint': 'chrome'},
        'reality': {'enabled': true, 'public_key': _validPbk, ...reality},
      },
    };

void main() {
  setUpAll(loadTestRegistry);

  test('valid client_version is preserved in model, emit, and passes core gate',
      () {
    final parsed = parseSingboxConfigs([
      {
        'outbounds': [
          _vlessEntry(const {'client_version': '0.0.1'}),
        ],
      },
    ]);
    expect(parsed, hasLength(1));
    final vless = parsed.single as VlessSpec;
    expect(vless.tls.reality!.clientVersion, '0.0.1');

    final emitted = vless.emitRaw(const TemplateVars());
    final emittedReality = (emitted.map['tls'] as Map)['reality'] as Map;
    expect(emittedReality['client_version'], '0.0.1');

    final gate = applyRegistryGate(
      [Outbound(emitted.map)],
      coreVersion: '1.14.7-lx.45-rcv.1',
      coreBuildTags: kCoreBuildTags,
    );
    expect(gate.dropped, isEmpty);
    expect(gate.warnings, isEmpty);
  });

  test('missing build tag drops node with reality_client_version_core_unsupported',
      () {
    final entry = Outbound(_vlessEntry(const {'client_version': '0.0.1'}));
    final tagsWithoutRcv = Set<String>.from(kCoreBuildTags)
      ..remove('with_lx_reality_client_version');
    final gate = applyRegistryGate(
      [entry],
      coreVersion: '1.14.7-lx.45',
      coreBuildTags: tagsWithoutRcv,
    );
    expect(gate.dropped, hasLength(1));
    final codes = gate.warningsByEmittedTag['sota-rcv']
        ?.whereType<RegistryWarning>()
        .map((w) => w.code)
        .toList();
    expect(codes, contains('reality_client_version_core_unsupported'));
  });

  test('invalid client_version drops node', () {
    for (final bad in ['00.0.1', '256.0.1', 'abc']) {
      final entry = Outbound(_vlessEntry({'client_version': bad}));
      final gate = applyRegistryGate(
        [entry],
        coreVersion: '1.14.7-lx.45-rcv.1',
        coreBuildTags: kCoreBuildTags,
      );
      expect(gate.dropped, hasLength(1), reason: 'bad=$bad should drop_node');
      final codes = gate.warningsByEmittedTag['sota-rcv']
          ?.whereType<RegistryWarning>()
          .map((w) => w.code)
          .toList();
      expect(codes, contains('reality_client_version_invalid'),
          reason: 'bad=$bad');
    }
  });

  test('node without client_version omits the key', () {
    final parsed = parseSingboxConfigs([
      {
        'outbounds': [_vlessEntry(const {})],
      },
    ]);
    expect(parsed, hasLength(1));
    final vless = parsed.single as VlessSpec;
    expect(vless.tls.reality!.clientVersion, isNull);
    final emitted = vless.emitRaw(const TemplateVars());
    final emittedReality = (emitted.map['tls'] as Map)['reality'] as Map;
    expect(emittedReality.containsKey('client_version'), isFalse);
  });
}
