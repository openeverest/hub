# Percona Distribution for PostgreSQL

PostgreSQL clusters managed by the
[Percona Operator for PostgreSQL](https://github.com/percona/percona-postgresql-operator)
(v3.1.x),
wrapped as an OpenEverest **provider**.

Supports cluster topology with pgBouncer proxy and PostgreSQL versions 14 through 19.

## Source

- **Provider repo:** https://github.com/openeverest/provider-percona-postgresql
- **Chart:** `oci://ghcr.io/openeverest/charts/provider-percona-postgresql`

## Install (manual)

> The OpenEverest CLI install path (`everestctl extension install`) ships in
> Phase 2. Until then, use Helm directly:

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install provider-percona-postgresql \
  oci://ghcr.io/openeverest/charts/provider-percona-postgresql \
  --version 1.0.0 \
  --namespace "$OPENEVEREST_NAMESPACE" \
  --create-namespace
```
