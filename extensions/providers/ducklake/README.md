# DuckLake

An OpenEverest provider that creates a durable
[DuckLake](https://ducklake.select/) lakehouse as an `Instance`. Table data
lives as Parquet files in S3-compatible object storage, and a dedicated
PostgreSQL database (provisioned on CloudNativePG) keeps the catalog: tables,
snapshots and file references.

The provider owns the lakehouse state, not the compute. Pair it with the
[DuckDB plugin](../../plugins/plugin-duckdb/) to start DuckDB endpoints, run
SQL, import data and explore tables.

**Features:**
- Provisions the PostgreSQL database, role and DuckLake metadata schema, and a
  dedicated prefix in an existing `BackupStorage`
- Publishes a standard connection Secret with the catalog, storage and `ATTACH`
  details
- Catalog backups and point-in-time recovery; restore creates a new lakehouse
- Table inventory and report-first maintenance operations

> Early-stage (0.3.0): evaluated against SeaweedFS and a pinned MinIO release.
> Not for production use.

## Prerequisites

- A CloudNativePG-backed PostgreSQL instance for the catalog
  ([`cloudnative-pg`](../cloudnative-pg/) provider)
- An S3-compatible `BackupStorage`

## Source

- **Provider repo:** https://github.com/openeverest/provider-ducklake
- **Chart:** `oci://ghcr.io/openeverest/charts/provider-ducklake`

## Install (manual)

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install provider-ducklake \
  oci://ghcr.io/openeverest/charts/provider-ducklake \
  --version 0.3.0 \
  --namespace "$OPENEVEREST_NAMESPACE"
```
