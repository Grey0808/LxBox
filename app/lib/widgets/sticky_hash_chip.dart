import 'package:flutter/material.dart';

import '../models/direction.dart';
import '../services/l10n/locale_controller.dart';
import '../vpn/box_vpn_client.dart';

/// Choosing a domain granularity in the editor replaces the other one.
/// Imported settings are kept verbatim until the user actually changes them.
void setStickyComponent(Set<StickyHashKey> keys, StickyHashKey key, bool on) {
  if (!on) {
    keys.remove(key);
    return;
  }
  if (key == StickyHashKey.registrableDomain) keys.remove(StickyHashKey.domain);
  if (key == StickyHashKey.domain) keys.remove(StickyHashKey.registrableDomain);
  keys.add(key);
}

// checkConfig constructs the outbounds without starting a tunnel or probes.
const registrableDomainProbeConfig =
    '{"outbounds":[{"type":"direct","tag":"leaf"},'
    '{"type":"urltest","tag":"pool","outbounds":["leaf"],'
    '"mode":"balancer","balancer":{"sticky_hash":["registrable_domain"]}}]}';

Future<bool> _checkBundledCore() async =>
    (await BoxVpnClient.I.checkConfig(registrableDomainProbeConfig))?.ok ==
    true;

class StickyHashChip extends StatelessWidget {
  const StickyHashChip({
    super.key,
    required this.component,
    required this.selected,
    required this.onSelected,
    this.compact = true,
    this.checkCore = _checkBundledCore,
  });

  final StickyHashKey component;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final bool compact;
  final Future<bool> Function() checkCore;

  @override
  Widget build(BuildContext context) {
    final base = component == StickyHashKey.registrableDomain;
    return FilterChip(
      label: Text(
        base
            ? getLocalText.s("Base domain (eTLD+1)")
            : component.wire.replaceAll('_', ' '),
        style: const TextStyle(fontSize: 12),
      ),
      selected: selected,
      visualDensity: compact ? VisualDensity.compact : null,
      materialTapTargetSize: compact ? MaterialTapTargetSize.shrinkWrap : null,
      tooltip: base
          ? getLocalText.s(
              "Group subdomains of one site. Requires a sing-box-lx core with registrable_domain support.",
            )
          : null,
      onSelected: (on) async {
        if (base && on) {
          final ok = await checkCore();
          if (!context.mounted) return;
          if (!ok) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  getLocalText.s(
                    "This core did not confirm support for registrable_domain. The selection was not changed.",
                  ),
                ),
              ),
            );
            return;
          }
        }
        onSelected(on);
      },
    );
  }
}
