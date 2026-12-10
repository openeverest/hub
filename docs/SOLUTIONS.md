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

## Spike boundary

The initial Plugin Hub implementation creates and retries an install plan. It
does not infer that a Kubernetes `Instance` or `BackupStorage` already satisfies
a capability, provision resources, or guarantee transactional rollback across
releases. Those are follow-up phases after the generic solution contract is
validated.
