#!/usr/bin/env bash
# Lint extensions/ for structural rules that aren't expressible in JSON Schema:
#   - Top-level subdirs of extensions/ are exactly: providers, plugins, integrations,
#     _template, _deprecated
#   - Every extensions/{providers,plugins,integrations}/<name>/ contains formula.yaml + README.md
#   - <name> (directory) == metadata.name (formula)
#   - <name> appears in extensions/<type>/, where <type> matches metadata.type + 's'
#   - README.md is non-empty
#   - Only formula.yaml, README.md, and image files (svg/png/jpg/jpeg/webp/gif)
#     are allowed in an extension dir
#   - metadata.icon is set, references a relative file in the extension dir,
#     the file exists, and has an allowed image extension
#
# JSON Schema validation of each formula.yaml is run separately (see
# .github/workflows/validate.yaml).
#
# Requires: yq (mikefarah, v4+), bash 4+.
#
# Exit codes:
#   0 — all checks pass
#   1 — at least one check failed

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
EXT_DIR="${ROOT_DIR}/extensions"

ALLOWED_TOP_LEVEL=(providers plugins integrations _template _deprecated)
TYPE_DIRS=(providers plugins integrations)
ALLOWED_FILES=(formula.yaml README.md)
ALLOWED_IMAGE_EXTS=(svg png jpg jpeg webp gif)

failures=0
fail() {
  printf 'FAIL: %s\n' "$*" >&2
  failures=$((failures + 1))
}
ok() {
  printf 'OK:   %s\n' "$*"
}

contains() {
  local needle=$1
  shift
  local item
  for item in "$@"; do
    [[ "$item" == "$needle" ]] && return 0
  done
  return 1
}

# 1. Check top-level subdirs of extensions/
if [[ ! -d "$EXT_DIR" ]]; then
  fail "extensions/ directory not found at $EXT_DIR"
else
  for entry in "$EXT_DIR"/*/; do
    name=$(basename "$entry")
    if contains "$name" "${ALLOWED_TOP_LEVEL[@]}"; then
      ok "extensions/$name is an allowed top-level directory"
    else
      fail "extensions/$name is not an allowed top-level directory (allowed: ${ALLOWED_TOP_LEVEL[*]})"
    fi
  done
fi

# 2. Walk the type directories — _template and _deprecated are exempt.
for type_dir in "${TYPE_DIRS[@]}"; do
  full_type_dir="$EXT_DIR/$type_dir"
  [[ -d "$full_type_dir" ]] || continue

  for ext_dir in "$full_type_dir"/*/; do
    [[ -d "$ext_dir" ]] || continue
    dir_name=$(basename "$ext_dir")
    rel_dir="extensions/$type_dir/$dir_name"

    formula="$ext_dir/formula.yaml"
    readme="$ext_dir/README.md"

    # 2a. Required files
    if [[ ! -f "$formula" ]]; then
      fail "$rel_dir/ missing formula.yaml"
      continue
    fi
    if [[ ! -f "$readme" ]]; then
      fail "$rel_dir/ missing README.md"
    elif [[ ! -s "$readme" ]]; then
      fail "$rel_dir/README.md is empty"
    fi

    # 2b. Only allowed files (formula.yaml, README.md, or image files)
    while IFS= read -r entry; do
      base=$(basename "$entry")
      if contains "$base" "${ALLOWED_FILES[@]}"; then
        continue
      fi
      ext="${base##*.}"
      ext="${ext,,}"  # lowercase
      if [[ "$base" == *.* ]] && contains "$ext" "${ALLOWED_IMAGE_EXTS[@]}"; then
        continue
      fi
      fail "$rel_dir/$base is not an allowed file (allowed: ${ALLOWED_FILES[*]}, or image files: ${ALLOWED_IMAGE_EXTS[*]})"
    done < <(find "$ext_dir" -mindepth 1 -maxdepth 1 -type f)

    # 2c. metadata.name matches directory name
    meta_name=$(yq -r '.metadata.name // ""' "$formula")
    if [[ -z "$meta_name" ]]; then
      fail "$rel_dir/formula.yaml: metadata.name is missing or empty"
    elif [[ "$meta_name" != "$dir_name" ]]; then
      fail "$rel_dir/formula.yaml: metadata.name '$meta_name' must match directory name '$dir_name'"
    else
      ok "$rel_dir: name matches directory"
    fi

    # 2d. metadata.type matches parent directory (providers -> provider,
    # plugins -> plugin, integrations -> integration)
    expected_type="${type_dir%s}"  # strip trailing 's'
    meta_type=$(yq -r '.metadata.type // ""' "$formula")
    if [[ "$meta_type" != "$expected_type" ]]; then
      fail "$rel_dir/formula.yaml: metadata.type '$meta_type' must be '$expected_type' (under extensions/$type_dir/)"
    else
      ok "$rel_dir: type matches parent directory"
    fi

    # 2e. metadata.icon is set, points to a local file in the extension dir,
    # the file exists, and has an allowed image extension.
    meta_icon=$(yq -r '.metadata.icon // ""' "$formula")
    if [[ -z "$meta_icon" ]]; then
      fail "$rel_dir/formula.yaml: metadata.icon is required (relative path to a logo file in this directory, e.g., ./logo.svg)"
    elif [[ "$meta_icon" =~ ^https?:// ]]; then
      fail "$rel_dir/formula.yaml: metadata.icon must be a relative path to a file in this directory, not a URL ('$meta_icon')"
    else
      icon_rel="${meta_icon#./}"
      if [[ "$icon_rel" == /* || "$icon_rel" == *..* ]]; then
        fail "$rel_dir/formula.yaml: metadata.icon '$meta_icon' must be a relative path within this directory"
      else
        icon_file="$ext_dir/$icon_rel"
        if [[ ! -f "$icon_file" ]]; then
          fail "$rel_dir/formula.yaml: metadata.icon points to '$meta_icon' but $rel_dir/$icon_rel does not exist"
        else
          icon_ext="${icon_rel##*.}"
          icon_ext="${icon_ext,,}"
          if [[ "$icon_rel" != *.* ]] || ! contains "$icon_ext" "${ALLOWED_IMAGE_EXTS[@]}"; then
            fail "$rel_dir/formula.yaml: metadata.icon '$meta_icon' must use one of: ${ALLOWED_IMAGE_EXTS[*]}"
          else
            ok "$rel_dir: icon present ($icon_rel)"
          fi
        fi
      fi
    fi
  done
done

# 3. Global slug uniqueness across all type directories
declare -A seen=()
while IFS= read -r f; do
  n=$(yq -r '.metadata.name // ""' "$f")
  [[ -z "$n" ]] && continue
  if [[ -n "${seen[$n]:-}" ]]; then
    fail "duplicate slug '$n' in $f and ${seen[$n]}"
  else
    seen[$n]=$f
  fi
done < <(find "${TYPE_DIRS[@]/#/$EXT_DIR/}" -mindepth 2 -maxdepth 2 -name formula.yaml 2>/dev/null)

# 4. Solution recipes use a separate schema and never own Helm artifacts.
SOL_DIR="${ROOT_DIR}/solutions"
if [[ -d "$SOL_DIR" ]]; then
  for solution_dir in "$SOL_DIR"/*/; do
    [[ -d "$solution_dir" ]] || continue
    dir_name=$(basename "$solution_dir")
    rel_dir="solutions/$dir_name"
    formula="$solution_dir/formula.yaml"
    readme="$solution_dir/README.md"
    [[ -f "$formula" ]] || fail "$rel_dir/ missing formula.yaml"
    [[ -s "$readme" ]] || fail "$rel_dir/README.md is missing or empty"
    if [[ -f "$formula" ]]; then
      meta_name=$(yq -r '.metadata.name // ""' "$formula")
      [[ "$meta_name" == "$dir_name" ]] \
        || fail "$rel_dir/formula.yaml: metadata.name '$meta_name' must match directory name '$dir_name'"
      icon_rel=$(yq -r '.metadata.icon // ""' "$formula")
      [[ "$icon_rel" == ./* && "$icon_rel" != *..* && -f "$solution_dir/${icon_rel#./}" ]] \
        || fail "$rel_dir/formula.yaml: metadata.icon '$icon_rel' does not exist"
      if ! yq -o=json -I=0 . "$formula" | jq -e '
        def acyclic($deps; $id; $stack):
          if ($stack | index($id)) then false
          else
            all(($deps[$id] // [])[];
              . as $dependency
              | acyclic($deps; $dependency; $stack + [$id]))
          end;
        ([.spec.requirements[].id] + [.spec.components[].id]) as $ids
        | ([.spec.requirements[].id] | sort) as $requirements
        | ([.spec.components[].id] | sort) as $components
        | (.spec.components | map({key: .id, value: (.dependsOn // [])}) | from_entries) as $dependencies
        | (($ids | length) == ($ids | unique | length))
          and all(.spec.requirements[]; ([.satisfiers[] | select(.default == true)] | length) <= 1)
          and all(.spec.components[];
            all((.dependsOn // [])[]; . as $id | $components | index($id))
            and all((.requires // [])[]; . as $id | $requirements | index($id)))
          and all($components[]; . as $id | acyclic($dependencies; $id; []))
      ' >/dev/null; then
        fail "$rel_dir/formula.yaml has duplicate IDs, multiple default satisfiers, unresolved dependencies, or dependency cycles"
      fi
      while IFS=: read -r type name; do
        ref="extensions/${type}s/${name}/formula.yaml"
        [[ -f "$ROOT_DIR/$ref" ]] || fail "$formula references missing extension $type:$name ($ref)"
      done < <(
        yq -o=json -I=0 '
          [.spec.requirements[].satisfiers[].extensionRef,
           .spec.components[].extensionRef]
          | .[] | "\(.type):\(.name)"
        ' "$formula" | jq -r .
      )
    fi
  done
fi

if (( failures > 0 )); then
  printf '\n%d check(s) failed.\n' "$failures" >&2
  exit 1
fi
printf '\nAll structural checks passed.\n'
