# KiviDB

[KiviDB](https://github.com/kividbio/kividb) clusters managed by
[kividb-operator](https://github.com/kividbio/kividb-operator), wrapped as an
OpenEverest provider. KiviDB is a multi-threaded, Redis-compatible database
written in Rust.

Supports replicated and sharded topologies, snapshot backups to object
storage with restore into a new instance, TLS, the engine's Lua, TLS and full
variants, engine settings and metrics. Alpha: built and tested on kind with
OpenEverest 2.0.0-alpha.1.

## Source

- **Provider repo:** https://github.com/kividbio/openeverest-provider-kividb
- **Chart:** `oci://ghcr.io/kividbio/openeverest-provider-kividb-chart`

## Install (manual)

> The OpenEverest CLI install path (`everestctl extension install`) ships in
> Phase 2. Until then, use Helm directly:

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install provider-kividb \
  oci://ghcr.io/kividbio/openeverest-provider-kividb-chart \
  --version 0.1.0 \
  --namespace "$OPENEVEREST_NAMESPACE"
```

kividb-operator ships as a bundled Helm subchart and is installed with the
provider. To use an operator that is already in the cluster, set
`operator.enabled=false`.
