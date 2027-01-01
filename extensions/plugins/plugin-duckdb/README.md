# DuckDB

An OpenEverest generic plugin that runs [DuckDB](https://duckdb.org/) compute
on demand for [DuckLake](https://ducklake.select/) lakehouses. It adds a
**DuckDB Explorer** to instance pages and the sidebar.

The data stays in the lakehouse managed by the
[DuckLake provider](../../providers/ducklake/); the plugin only owns the
compute and access, so endpoints can be created, replaced or removed without
touching the tables.

**Features:**
- Start read-only endpoints (CPU-based autoscaling) or a single protected
  writer endpoint, directly from the Explorer
- Browse tables, run SQL, cancel long queries, and view snapshot history
- Import PostgreSQL tables from the UI without exposing credentials to the
  browser
- Column profiles, charts, search and CSV/JSON export on the returned rows
- Versioned client API for applications, and `DuckDBJob` resources for one-shot
  or scheduled PostgreSQL, CSV, JSON and Parquet imports and exports
- Access follows OpenEverest users and grants
  ([`plugin-user-management`](../plugin-user-management/))

> Early-stage (0.3.0). Not for production use.

## Source

- **Plugin repo:** https://github.com/openeverest/plugin-duckdb
- **Chart:** `oci://ghcr.io/openeverest/charts/plugin-duckdb`

## Install (manual)

Install the [DuckLake provider](../../providers/ducklake/) first to get
lakehouses to explore. The chart can also run without OpenEverest, but the
complete analytics stack requires both extensions.

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install plugin-duckdb \
  oci://ghcr.io/openeverest/charts/plugin-duckdb \
  --version 0.3.0 \
  --namespace "$OPENEVEREST_NAMESPACE" \
  --set openeverest.enabled=true
```

The chart can also run without OpenEverest as a standalone Kubernetes
controller; leave `openeverest.enabled` unset for that mode.
