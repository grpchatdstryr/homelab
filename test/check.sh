#!/usr/bin/env bash
# Builds every file the way Flux would and checks it. Changes nothing, needs no cluster.
# Needs helm and kubectl. Also uses kubeconform when it is installed.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
bad() { echo "  PROBLEM: $*"; fail=1; }
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT

echo "== scripts"
bash -n homelab && sh -n platform/backup/backup.sh

echo "== secrets"
for f in $(git ls-files -co --exclude-standard | grep -E '\.sops\.yaml$' | grep -v '^\.sops\.yaml$' || true); do
  grep -q '^sops:' "$f" || bad "$f is not encrypted"
done
if git ls-files | grep -E '(^|/)(age\.key|.*\.agekey|secret\.yaml)$'; then bad "the files above must not be in git"; fi

echo "== versions"
if grep -rnE '^\s+image: \S+:(latest|stable|release|main)\s*$' apps; then bad "pick a real version, or an update cannot be undone"; fi

echo "== clusters"
for c in server practice; do
  kubectl kustomize "clusters/$c" >"$out/$c.yaml"
  kubectl kustomize "clusters/$c/apps" >"$out/$c-apps.yaml"
done
for p in core gateway; do kubectl kustomize "platform/$p" >"$out/$p.yaml"; done

echo "== apps"
mkdir -p "$out/all"
{ printf 'components: [%s]\nresources:\n' "../apps/defaults"
  for a in apps/*/app.yaml; do echo "  - ../$(dirname "$a")"; done; } >"$out/all/kustomization.yaml"
cp -R apps "$out/apps"
kubectl kustomize "$out/all" >"$out/apps.yaml"
for a in apps/*/app.yaml; do
  name=$(basename "$(dirname "$a")")
  grep -q -- "- \.\./\.\./\.\./apps/$name\( \|\$\)" clusters/server/apps/kustomization.yaml || bad "apps/$name is missing from clusters/server/apps/kustomization.yaml"
  grep -q 'chart: own' "$a" && continue
  # The chart's settings are the part of the file below "values:".
  sed -n '/^  values:/,$p' "$a" | sed 1d | sed 's/^    //; s/\${DOMAIN}/example.com/g; s/\${[A-Z_]*}/x/g' >"$out/values.yaml"
  helm template "$name" charts/app -n apps -f "$out/values.yaml" --set domain=example.com >"$out/app-$name.yaml" || bad "apps/$name does not build"
done

if command -v kubeconform >/dev/null 2>&1; then
  echo "== Kubernetes rules"
  crds='https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
  # Fill in the real settings, as Flux does.
  sed -n 's/^  \([A-Z_]*\): *"\{0,1\}\([^"#]*[^"# ]\).*/s#\${\1}#\2#g/p' clusters/server/settings.yaml >"$out/fill.sed"
  printf 's#${REPO_URL}#https://example.com/x#g\ns#${REPO_BRANCH}#main#g\ns#${CLUSTER}#server#g\n' >>"$out/fill.sed"
  sed -i.bak -f "$out/fill.sed" "$out"/*.yaml
  kubeconform -strict -summary -ignore-missing-schemas -schema-location default -schema-location "$crds" \
    "$out"/server*.yaml "$out"/practice*.yaml "$out"/core.yaml "$out"/gateway.yaml "$out"/apps.yaml "$out"/app-*.yaml || fail=1
fi
[ $fail = 0 ] && echo "all good" || { echo "found problems"; exit 1; }
