# Hub solutions

A **solution** is a product-level Hub recipe that composes existing extensions.
It is not a Helm chart and does not create a new Helm release.

Solutions are stored in `solutions/<name>/formula.yaml` and validated by
`schemas/solution-v1.json`. They have two generic building blocks:

- **Requirements** describe capabilities needed by the workload, such as
  `postgresql.instance` or `object-storage.s3`. A requirement may name one or
  more extension satisfiers while still allowing the user to reuse compatible
  infrastructure that already exists.
- **Components** reference provider, plugin, or integration entries. They can
  declare ordering with `dependsOn` and capability dependencies with `requires`.

An installer consumes those references and plans ordinary install or upgrade
operations against each extension's existing Helm chart. This keeps release
ownership and upgrade lifecycles with the individual components.

The same requirement model can serve different products. For example, DuckLake
and Milvus solutions can both consume an `object-storage.s3` requirement while
offering different provider/plugin components.

## Guided-install boundary

Plugin Hub discovers concrete `Instance` and `BackupStorage` candidates for the
capabilities it supports, reports their readiness, and requires a selected
identity when the user chooses existing infrastructure. The first supported
capabilities are `postgresql.instance` and `object-storage.s3`.

Installing a provider satisfier and preparing its resource remain separate:
the plan can retry the provider's Helm action, but it does not claim that the
extension installation itself creates a ready resource. A solution is still a
client-guided sequence of ordinary Helm operations; there is no umbrella chart,
resource provisioner, transactional rollback, or server-side resumable
executor.
