# CloudNativePG

Highly available PostgreSQL clusters managed by
[CloudNativePG](https://cloudnative-pg.io/), wrapped as an OpenEverest
**provider**.

Supports replica-set topologies with bootstrap configuration, managed roles,
and PostgreSQL tuning. The CloudNativePG operator ships as a bundled Helm
subchart and is installed automatically with the provider.

## Source

- **Provider repo:** https://github.com/openeverest/provider-cloudnative-pg
- **Chart:** `oci://ghcr.io/openeverest/charts/provider-cloudnative-pg`

## Install (manual)

> The OpenEverest CLI install path (`everestctl extension install`) ships in
> Phase 2. Until then, use Helm directly:

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install provider-cloudnative-pg \
  oci://ghcr.io/openeverest/charts/provider-cloudnative-pg \
  --version 1.0.0 \
  --namespace "$OPENEVEREST_NAMESPACE" \
  --create-namespace
```
