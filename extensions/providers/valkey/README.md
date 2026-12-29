# Valkey

Valkey clusters managed by the
[Valkey Kubernetes Operator](https://github.com/valkey-io/valkey-operator),
wrapped as an OpenEverest provider.

Supports replication and sharded cluster topologies.

## Source

- **Provider repo:** https://github.com/openeverest/provider-valkey
- **Chart:** `oci://ghcr.io/openeverest/charts/provider-valkey`

## Install (manual)

> The OpenEverest CLI install path (`everestctl extension install`) ships in
> Phase 2. Until then, use Helm directly:

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install provider-valkey \
  oci://ghcr.io/openeverest/charts/provider-valkey \
  --version 0.3.0 \
  --namespace "$OPENEVEREST_NAMESPACE" \
  --create-namespace
```

The Valkey operator ships as a bundled Helm subchart and is installed
automatically with the provider — no separate install step is required.
