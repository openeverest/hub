# DuckDB Analytics with DuckLake

This solution is an experimental product-level recipe for installing a
DuckLake provider and its DuckDB query plugin as one guided Hub workflow.

The solution also installs the User Management plugin, which grants users access
to DuckDB from the Instance's Access tab.

The solution does not create an umbrella Helm release. Each referenced
extension keeps its own chart, version, upgrade, and uninstall lifecycle.

## Reusable requirements

- `postgresql.instance`: a PostgreSQL catalog that can be supplied by an
  existing `Instance` or by the CloudNativePG provider.
- `object-storage.s3`: an S3-compatible `BackupStorage` that can be supplied
  by existing infrastructure or an object-storage provider such as SeaweedFS.

The guided plan lists matching namespace/name identities. Existing objects must
be ready before dependent components can be applied. Installing CNPG or
SeaweedFS only installs those providers; users still create and select the
`Instance` or `BackupStorage` separately.

The capability-oriented requirement model is intended for reuse by other
solutions, including Milvus and future workloads that consume S3.
