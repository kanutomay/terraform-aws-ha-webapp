#!/usr/bin/env bash
# Regenerates the terraform-docs sections of every README.md.
# Uses the same terraform-docs version as CI (the terraform-docs/gh-actions bundled version).
# Usage:
#   ./scripts/gen-docs.sh

set -euo pipefail # Exit on error, unset variable, or pipe failure

cd "$(dirname "$0")/.." # Change to the root directory of the project

tfdocs() {
  podman run --rm -v "$PWD":/src:z -w /src \
    quay.io/terraform-docs/terraform-docs:0.20.0 "$@"
}

for d in modules/alb modules/compute modules/network modules/observability; do
  tfdocs -c .terraform-docs-leaf.yml "$d"
done
tfdocs -c .terraform-docs-root.yml envs/dev
tfdocs -c .terraform-docs-root.yml bootstrap/github-oidc
