# DocumentDB

MongoDB-compatible document databases built on PostgreSQL, managed by the
[DocumentDB Kubernetes Operator](https://github.com/documentdb/documentdb-kubernetes-operator)
and wrapped as an OpenEverest provider.

Supports replicated clusters with one primary and up to two replicas,
automatic failover, TLS, Prometheus metrics, and snapshot-based backups and
restores. Point-in-time recovery and sharding are not supported.

## Source

- **Provider repo:** https://github.com/openeverest/provider-documentdb
- **Chart:** `oci://ghcr.io/openeverest/charts/provider-documentdb`

## Prerequisites

OpenEverest and [cert-manager](https://cert-manager.io/docs/installation/helm/)
must already be installed. For backups, the cluster also needs the VolumeSnapshot
CRDs and a snapshot-capable CSI driver.

## Install (manual)

> The OpenEverest CLI install path (`everestctl extension install`) ships in
> Phase 2. Until then, use Helm directly:

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install provider-documentdb \
  oci://ghcr.io/openeverest/charts/provider-documentdb \
  --version 0.1.0 \
  --namespace "$OPENEVEREST_NAMESPACE" \
  --create-namespace
```

The DocumentDB operator and its CloudNativePG dependency are installed as
bundled chart dependencies. DocumentDB backups use Kubernetes VolumeSnapshots;
they are not OpenEverest `Backup` resources and do not appear in the backup UI.
