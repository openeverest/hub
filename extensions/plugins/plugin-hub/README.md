# Plugin Hub

An OpenEverest generic plugin that surfaces the [official extension catalog](https://github.com/openeverest/hub)
directly in the OpenEverest UI, showing which plugins and providers are
available and which are currently installed on your cluster.

**Features:**
- Searchable, filterable table of all catalog entries (plugins and providers)
- Install status, default-channel version, and categories per entry
- Per-entry detail drawer with a copy-pasteable `helm install` command
- Backend-side join of the hub catalog and the live `InstalledExtension` list (one round-trip)
- Stale-tolerant: catalog is cached with a 5-minute TTL; last successful
  response is served with `X-Hub-Stale: true` if the upstream is unreachable

## Source

- **Plugin repo:** https://github.com/openeverest/plugin-hub
- **Chart:** `oci://ghcr.io/openeverest/charts/plugin-hub`

## Install (manual)

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install plugin-hub \
  oci://ghcr.io/openeverest/charts/plugin-hub \
  --version 0.5.1 \
  --namespace "$OPENEVEREST_NAMESPACE"
```

Open the OpenEverest UI — **Plugin Hub** appears in the sidebar.
