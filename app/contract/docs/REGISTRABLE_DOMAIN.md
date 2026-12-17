# Registrable-domain pool affinity

The fork contract 1.1.216-grey0808.1 adds the optional `registrable_domain` value to
`direction.auto.sticky_hash` and the current backup schema. A supported core
uses the registrable site boundary for this component of the pool hash: for
example, `www.example.co.uk` and `login.example.co.uk` share `example.co.uk`.
Combine it with `process` for separate affinity per application.

The existing `domain` value continues to use the full hostname and defaults
are unchanged. Do not select both domain values when you want subdomains to
share a slot: the full-name component would distinguish them again. A new
sing-box-lx/libbox build is required before using this value in a running config;
older backup schema 0.12 is unchanged.
