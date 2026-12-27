# OpenEverest Extension Hub

The central, community-driven catalog of installable extensions for
[OpenEverest](https://github.com/openeverest/openeverest):

- **Providers** — database operators that OpenEverest manages (see
  [spec 001](https://github.com/openeverest/specs/blob/main/specs/001-plugins-architecture.md)).
- **Generic plugins** — UI / CLI / backend extensions of OpenEverest itself
  (see [spec 003](https://github.com/openeverest/specs/blob/main/specs/003-generic-plugins.md)).
- **Integrations** — connections between OpenEverest and an external system,
  such as a monitoring backend (PMM, Prometheus, Coroot).
- **Solutions** — product-level recipes that compose reusable extension
  requirements and components without creating an umbrella Helm release (see
  [Solutions](docs/SOLUTIONS.md)).

This repository follows the **formula / pointer** model: each entry under
`extensions/` is a small YAML file pointing at an OCI artifact (Helm chart)
hosted in the author's own registry. A CI workflow regenerates the aggregated
`index/index.json` on every merge to `main`.

See [spec 005 — Extension Hub](https://github.com/openeverest/specs/blob/main/specs/005-extension-hub.md)
for the full design.

## Status

**Phase 1 — Developer Preview.** This repo currently provides the formula
catalog, the JSON Schema, PR validation, and a generated `index.json`. The
`everestctl extension` CLI, in-product UI, supply-chain signing, and the
browseable website ship in later phases.

## Consuming the index

The index is published directly from `main` and served by the GitHub raw CDN:

```
https://raw.githubusercontent.com/openeverest/hub/main/index/index.json
```

It is committed to the repo, so you can also `curl` any branch/commit directly.

Every chart channel lists, next to its `ref` and `version` (also repeated as
`head`), the chart releases that belong to it, newest first:

```json
"releases": [
  {"version": "0.6.0", "digest": "sha256:…", "contractVersion": "2.0.0-alpha.1", "kubeVersion": ">=1.32.0-0"},
  {"version": "0.5.0", "digest": "sha256:…"}
]
```

`contractVersion` is the OpenEverest contract version the release was built
against (the chart's `openeverest.io/contract-version` annotation) and
`kubeVersion` the chart's Kubernetes range; each is omitted when the chart
does not declare it. Installers should offer the newest release whose
`contractVersion` the cluster's OpenEverest accepts, rather than only the
head. See [docs/PUBLISHING.md](docs/PUBLISHING.md#compatibility).

Every entry also records its `publisher`, the GitHub account that owns its
`sourceRepo` (or else the `ghcr.io` namespace of its charts), and
`thirdParty`, which is `false` only for extensions published by the
openeverest organisation. Both are derived from the formula, not declared in
it. See [docs/PUBLISHING.md](docs/PUBLISHING.md#publisher).

## Repository layout

```
hub/
├── extensions/
│   ├── providers/
│   │   └── <name>/
│   │       ├── formula.yaml
│   │       ├── README.md
│   │       └── logo.svg          # optional
│   ├── plugins/
│   │   └── <name>/
│   │       ├── formula.yaml
│   │       ├── README.md
│   │       └── logo.svg          # optional
│   ├── integrations/
│   │   └── <name>/
│   │       ├── formula.yaml
│   │       ├── README.md
│   │       └── logo.svg          # optional
├── solutions/
│   └── <name>/
│       ├── formula.yaml
│       ├── README.md
│       └── logo.svg
│   └── _template/                # copy this when submitting a new extension
│       └── formula.yaml
├── schemas/
│   └── formula-v1.json           # JSON Schema for formula.yaml
├── index/
│   └── index.json                # auto-generated; do not edit by hand
├── docs/
│   └── PUBLISHING.md             # how to add an extension
└── .github/
    ├── workflows/
    │   ├── validate.yaml         # PR: schema + lint + index build (strict)
    │   ├── verify-core-module.yaml  # PR + weekly: binaries don't link the core module
    │   └── build-index.yaml      # main: regenerate and commit index.json
    └── scripts/
        ├── validate-extensions.sh
        ├── build-index.sh
        ├── verify-core-module.sh # go version -m on every chart image's binaries
        ├── lib/core-module.awk   # classifies go version -m output for it
        ├── lib/releases.jq       # SemVer + channel rules used by build-index.sh
        ├── lib/publisher.jq      # publisher / thirdParty rules used by build-index.sh
        └── tests/                # offline tests for build-index.sh and verify-core-module.sh
```

## Adding an extension

See [docs/PUBLISHING.md](docs/PUBLISHING.md).

## License

The catalog content (formulas, schemas, scripts) is licensed
[Apache-2.0](LICENSE). Individual extensions retain their own licenses, declared
in `metadata.license` of each formula.
