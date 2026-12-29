# Database Branching

Create instant, writable branches of OpenEverest databases for development,
testing, migration validation, preview environments and AI-agent workflows.
The plugin supports clone and snapshot branches, resets, restore points,
rollback and promotion for supported providers.

**Source:** https://github.com/solanicaio/plugin-branching

**Documentation:** https://solanica.io/docs/extensions/plugin-branching/overview

**License:** Apache-2.0

## Install

The chart is published publicly to GHCR:

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install plugin-branching \
  oci://ghcr.io/solanicaio/charts/plugin-branching \
  --version 0.2.1 \
  --namespace "$OPENEVEREST_NAMESPACE"
```

On upgrades, apply the chart's CRDs before upgrading because Helm does not
upgrade CRDs automatically. See the [release notes](https://github.com/solanicaio/plugin-branching/releases/tag/v0.2.1)
for the upgrade commands and the [plugin documentation](https://solanica.io/docs/extensions/plugin-branching/overview)
for requirements and configuration.

## Supported providers

- `provider-cloudnative-pg`
- `mariadb`
- `mssql`

Provided and maintained by [Solanica](https://solanica.io).
