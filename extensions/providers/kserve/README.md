# KServe

Machine-learning and LLM model serving on Kubernetes powered by
[KServe](https://kserve.github.io/website/), wrapped as an OpenEverest
**provider**.

Supports two topologies: `llm` (generative serving via vLLM, backed by KServe's
`LLMInferenceService`) and `predictor` (predictive model serving via KServe's
`InferenceService`). Ships GPU scheduling, autoscaling, optional TLS on the
shared Envoy AI Gateway, and a curated Hugging Face model catalog surfaced in
the UI.

> This provider is in development/testing. Do not use in production.

## Source

- **Provider repo:** https://github.com/openeverest/provider-kserve
- **Chart:** `oci://ghcr.io/openeverest/charts/provider-kserve`

## Install (manual)

> The OpenEverest CLI install path (`everestctl extension install`) ships in
> Phase 2. Until then, use Helm directly:

```bash
# The namespace OpenEverest runs in: openeverest-system on fresh installs,
# everest-system on installs migrated from v1.
OPENEVEREST_NAMESPACE=openeverest-system

helm install provider-kserve \
  oci://ghcr.io/openeverest/charts/provider-kserve \
  --namespace "$OPENEVEREST_NAMESPACE"
```

The chart bundles the KServe controllers. cert-manager must already run in the
cluster ([installation](https://cert-manager.io/docs/installation/helm/)). See the [provider README](https://github.com/openeverest/provider-kserve#readme)
for KServe CRD handling, GPU/CPU compute profiles, and gated-model tokens.
