# Audit

An OpenEverest generic plugin that subscribes to the platform event stream,
stores every event and adds an **Audit** page to the sidebar for browsing the
audit log: who did what, when, to which resource.

**Features:**
- Events over time, stacked by severity, with preset or custom time ranges.
- Filters by engine, kind, event reason, namespace, actor, severity and
  database/object name, plus free-text search. Filters are kept in the URL so
  a view can be shared.
- Export of the matching events as CSV or JSON.

Events are stored in an embedded SQLite database on a persistent volume.

## Requirements

The plugin reads events with its own identity, so it needs no user account or
credentials Secret. This requires an OpenEverest release newer than
2.0.0-alpha.2 and a chart newer than 0.2.1.

- To also record logins and logouts, add this line to the OpenEverest RBAC
  policy:

  ```
  p, plugin:main/plugin-audit, platform-events, read, *
  ```

- If OpenEverest runs in another namespace or uses a custom workload-token
  audience, set `auth.workloadTokenAudience`. See the
  [plugin README](https://github.com/solanicaio/plugin-audit#authentication).

### OpenEverest 2.0.0-alpha.2 and earlier

Use chart 0.2.1 on 2.0.0-alpha.2 and chart 0.2.0 on 2.0.0-alpha.1. The plugin
reads events as an OpenEverest user: create a Secret with `username` and
`password` keys for a user allowed to read events, and add
`--version <chart-version>` and
`--set auth.credentialsSecretName=<secret-name>` to the install command. The
RBAC policy for an auditor role is in the chart's
[`values.yaml`](https://github.com/solanicaio/plugin-audit/blob/v0.2.1/charts/audit/values.yaml).

## Source

- **Plugin repo:** https://github.com/solanicaio/plugin-audit
- **Chart:** `oci://ghcr.io/solanicaio/charts/audit`

## Install (manual)

```bash
helm upgrade audit \
  oci://ghcr.io/solanicaio/charts/audit \
  --namespace everest-system \
  --set image.repository=ghcr.io/solanicaio/plugin-audit \
  --install
```

`image.repository` must be set: the chart's default image repository is not
published.
