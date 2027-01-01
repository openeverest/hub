#!/usr/bin/env bash
# Check that no extension binary links the OpenEverest core module.
#
# OpenEverest core split its Go module for 2.0.0: extensions build against
# github.com/openeverest/openeverest/api/v2, .../provider-runtime/v2,
# .../backupstorageclasses/v2 and .../client/v2, and must stop linking the root
# module github.com/openeverest/openeverest/v2. A binary that links both the
# root module and api/v2 registers the CRD Go types twice and fails at startup
# with "Double registration". `provider-sdk migrate` moves an extension to the
# new modules. See openeverest/plugin-hub#54.
#
# For every chart channel of every formula (or of the formulas given), this
# script renders the chart with its default values, collects the images of its
# containers and initContainers, exports each image's linux/amd64 filesystem
# with crane (no Docker daemon), and reads the build info of every Go binary
# in it with `go version -m`. A binary that links:
#
#   - github.com/openeverest/openeverest/v2 and .../api/v2: error (the mixed
#     build that crashes);
#   - github.com/openeverest/openeverest/v2 only: warning, or error when
#     ENFORCE_LEAF_CORE=true. Every extension links core until it migrates, so
#     the workflow turns this on right after OpenEverest 2.0.0-rc.1, once the
#     first-party extensions are re-released on it.
#
# The module that pulled core in cannot be named: `go version -m` lists the
# flat set of linked modules, not the import graph. Each finding lists the
# other github.com/openeverest/... modules linked alongside core instead (such
# as github.com/openeverest/provider-sdk or .../monitoring-pmm/api): the
# candidates to update or migrate.
#
# A chart that does not render with its default values, and an image that
# cannot be exported, are warnings and skipped. Each image is exported once per
# run: a later chart that uses it reuses the result.
#
# Usage:
#   bash .github/scripts/verify-core-module.sh [FORMULA...]
#   bash .github/scripts/verify-core-module.sh --changed-since REF
#
#   FORMULA          formula.yaml paths to check (default: every extension)
#   --changed-since  check the formula.yaml files changed between REF and HEAD
#                    (git diff REF...HEAD), or every extension when this check
#                    itself changed. Pull requests run in this mode.
#
# Environment:
#   ENFORCE_LEAF_CORE=true  linking core without api/v2 is an error, not a
#                           warning (default: false)
#   CRANE, GO, HELM         binaries to use (default: crane, go, helm)
#   HUB_ROOT_DIR            repository root (default: derived from this path)
#
# Requires: yq (mikefarah, v4+), helm 3.8+, crane, go 1.18+, tar, awk.
# Exits non-zero if any binary fails the check.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="${HUB_ROOT_DIR:-$(cd "${SCRIPT_DIR}/../.." && pwd)}"
EXT_DIR="${ROOT_DIR}/extensions"
CLASSIFY="${SCRIPT_DIR}/lib/core-module.awk"
CRANE="${CRANE:-crane}"
GO="${GO:-go}"
HELM="${HELM:-helm}"
ENFORCE_LEAF_CORE="${ENFORCE_LEAF_CORE:-false}"
PLATFORM="linux/amd64"

# Files of this check: when a pull request changes one, every extension is
# checked.
SELF_FILES='^\.github/(scripts/verify-core-module\.sh|scripts/lib/core-module\.awk|workflows/verify-core-module\.yaml)$'

all_formulas() {
  find "$EXT_DIR/providers" "$EXT_DIR/plugins" "$EXT_DIR/integrations" \
    -mindepth 2 -maxdepth 2 -name formula.yaml 2>/dev/null | sort
}

for tool in yq "$HELM" "$CRANE" "$GO" tar awk git; do
  if ! command -v "$tool" >/dev/null; then
    echo "::error::$tool is required but was not found."
    exit 1
  fi
done

formulas=()
if [[ "${1:-}" == "--changed-since" ]]; then
  base=${2:?--changed-since needs a git ref}
  if ! changed=$(git -C "$ROOT_DIR" diff --name-only "${base}...HEAD" --); then
    echo "::error::Cannot diff against $base"
    exit 1
  fi
  if grep -qE "$SELF_FILES" <<< "$changed"; then
    echo "This check changed: checking every extension."
    while IFS= read -r f; do formulas+=("$f"); done < <(all_formulas)
  else
    while IFS= read -r f; do
      # A deleted formula has nothing left to check.
      [[ -f "$ROOT_DIR/$f" ]] && formulas+=("$ROOT_DIR/$f")
    done < <(grep -E '^extensions/(providers|plugins|integrations)/[^/]+/formula\.yaml$' <<< "$changed")
  fi
elif (( $# > 0 )); then
  formulas=("$@")
else
  while IFS= read -r f; do formulas+=("$f"); done < <(all_formulas)
fi

if (( ${#formulas[@]} == 0 )); then
  echo "No extension formula to check."
  exit 0
fi

tmp=${RUNNER_TEMP:-${TMPDIR:-/tmp}}
WORK=$(mktemp -d "${tmp%/}/verify-core-module.XXXXXX")
# go version prints cleaned paths: clean this one too, so it can be stripped.
WORK=$(cd "$WORK" && pwd)
# Image filesystems can hold read-only directories: make them removable.
cleanup() { chmod -R u+rwX "$WORK" 2>/dev/null; rm -rf "$WORK"; }
trap cleanup EXIT
mkdir -p "$WORK/images"

charts=0
charts_skipped=0
images=0
images_skipped=0
binaries=0
errors=0
warnings=0
findings=()

# scan_image IMAGE RESULT: export IMAGE and write the classification of its Go
# binaries to RESULT, one line per binary (see lib/core-module.awk).
scan_image() {
  local image=$1 result=$2 rootfs="$WORK/rootfs" status
  rm -rf "$rootfs"
  mkdir -p "$rootfs"
  "$CRANE" export --platform "$PLATFORM" "$image" - </dev/null 2>"$WORK/crane.err" \
    | tar -x -f - -C "$rootfs" --no-same-owner 2>"$WORK/tar.err"
  status=("${PIPESTATUS[@]}")
  if (( status[0] != 0 )); then
    cat "$WORK/crane.err"
    return 1
  fi
  # tar also fails on entries an unprivileged user cannot create (device
  # nodes): those are no Go binaries, so only an empty filesystem is fatal.
  if (( status[1] != 0 )) && [[ -z "$(ls -A "$rootfs")" ]]; then
    cat "$WORK/tar.err"
    return 1
  fi
  chmod -R u+rwX "$rootfs" 2>/dev/null
  # go version follows symlinks, and an absolute one would resolve on this
  # host rather than in the image. The files they point at are scanned anyway.
  find "$rootfs" -type l -delete
  # On a directory, go version reports every Go binary under it and skips
  # other files.
  "$GO" version -m "$rootfs" 2>/dev/null | awk -v strip="$rootfs" -f "$CLASSIFY" > "$result"
  chmod -R u+rwX "$rootfs" 2>/dev/null
  rm -rf "$rootfs"
}

# chart_images MANIFEST: the images of every container and initContainer in a
# rendered chart, de-duplicated. CRDs are skipped: their schemas have
# "containers" properties too.
chart_images() {
  yq -N '
    select(.kind != "CustomResourceDefinition")
    | .. | select(tag == "!!map")
    | (.containers, .initContainers) | select(tag == "!!seq") | .[]
    | select(tag == "!!map") | .image | select(tag == "!!str")
  ' "$1" | sort -u
}

for f in "${formulas[@]}"; do
  rel=${f#"${ROOT_DIR}/"}
  name=$(yq '.metadata.name' "$f")
  release=$(yq '.spec.install.helm.releaseName // .metadata.name' "$f")
  namespace=$(yq '.spec.install.helm.namespace // "everest-system"' "$f")

  channels=$(yq '
    .spec.artifacts.chart.channels // {}
    | to_entries[]
    | [.key, .value.ref, .value.version]
    | join("\t")
  ' "$f")

  if [[ -z "$channels" ]]; then
    echo "skip   $name (no chart artifact)"
    continue
  fi

  while IFS=$'\t' read -r channel ref version; do
    [[ -z "${ref:-}" ]] && continue
    chart="${ref}:${version}"
    label="$name [$channel] $chart"
    echo "::group::verify $label"

    manifest="$WORK/manifest.yaml"
    if ! "$HELM" template "$release" "$ref" --version "$version" \
        --namespace "$namespace" </dev/null >"$manifest" 2>"$WORK/helm.err"; then
      cat "$WORK/helm.err"
      echo "::endgroup::"
      echo "::warning file=${rel}::$label does not render with its default values; its images were not checked for the OpenEverest core module."
      charts_skipped=$((charts_skipped + 1))
      continue
    fi
    charts=$((charts + 1))

    chart_imgs=$(chart_images "$manifest")
    if [[ -z "$chart_imgs" ]]; then
      echo "no container images in $chart"
    fi

    annotations=()
    while IFS= read -r image; do
      [[ -z "$image" ]] && continue
      # Readable, and unique even where two names sanitize alike.
      key="$(printf '%s' "$image" | tr -c 'A-Za-z0-9._-' '_')-$(printf '%s' "$image" | cksum | cut -d' ' -f1)"
      result="$WORK/images/$key"
      if [[ -f "$result" ]]; then
        echo "image  $image (checked earlier in this run)"
      elif [[ -f "$result.failed" ]]; then
        echo "image  $image (could not be exported earlier in this run)"
        continue
      else
        echo "image  $image"
        if ! scan_image "$image" "$result.tmp"; then
          : > "$result.failed"
          annotations+=("::warning file=${rel}::$label: image $image could not be exported for $PLATFORM; it was not checked for the OpenEverest core module.")
          images_skipped=$((images_skipped + 1))
          continue
        fi
        mv "$result.tmp" "$result"
        images=$((images + 1))
        binaries=$((binaries + $(wc -l < "$result")))
      fi

      while IFS=$'\t' read -r status binary gover core api related; do
        echo "       $status $binary ($gover) core=$core api=$api"
        [[ "$status" == ok ]] && continue
        where="$label, image $image, binary $binary"
        hint="OpenEverest modules linked alongside it: $related."
        [[ "$related" == "-" ]] && hint="It links no other OpenEverest module, so its own go.mod most likely requires core."
        if [[ "$status" == mixed ]]; then
          annotations+=("::error file=${rel},title=Mixed OpenEverest core build::$where links both github.com/openeverest/openeverest/v2 $core and github.com/openeverest/openeverest/api/v2 $api, and fails at startup with \"Double registration\" of the CRD Go types. Run provider-sdk migrate to drop the core module. $hint")
          findings+=("error:   $where: core $core and api/v2 $api")
          errors=$((errors + 1))
        else
          level=warning
          if [[ "$ENFORCE_LEAF_CORE" == true ]]; then
            level=error
            errors=$((errors + 1))
          else
            warnings=$((warnings + 1))
          fi
          annotations+=("::${level} file=${rel},title=Links the OpenEverest core module::$where links the OpenEverest core module github.com/openeverest/openeverest/v2 $core; run provider-sdk migrate, which the catalog requires right after OpenEverest 2.0.0-rc.1. $hint")
          findings+=("$(printf '%-8s' "$level:") $where: core $core")
        fi
      done < "$result"
    done <<< "$chart_imgs"

    echo "::endgroup::"
    # Annotations go outside the group so they show in the log unfolded.
    for a in ${annotations[@]+"${annotations[@]}"}; do
      echo "$a"
    done
  done <<< "$channels"
done

echo
echo "Rendered $charts chart(s) (skipped $charts_skipped); exported $images image(s) (skipped $images_skipped); read $binaries Go binary(ies)."

if (( ${#findings[@]} > 0 )); then
  echo "Binaries linking github.com/openeverest/openeverest/v2:"
  for item in "${findings[@]}"; do
    echo "  - $item"
  done
fi

if (( errors > 0 )); then
  echo "::error::$errors binary(ies) fail the OpenEverest core module check. Run provider-sdk migrate on the extensions listed above."
  exit 1
fi

if (( warnings > 0 )); then
  echo "$warnings binary(ies) still link the OpenEverest core module; this becomes an error right after OpenEverest 2.0.0-rc.1, once the first-party extensions are re-released on it (ENFORCE_LEAF_CORE=true)."
else
  echo "No binary links the OpenEverest core module."
fi
