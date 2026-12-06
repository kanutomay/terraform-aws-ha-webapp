#!/usr/bin/env bash
# Script to set up GitHub repository variables and secrets for the ha-webapp project
# Usage:
#   ./setup_gh_vars_secrets.sh

set -euo pipefail # Exit on error, unset variable, or pipe failure

cd "$(dirname "$0")/.." # Change to the root directory of the project

tf() { terraform -chdir=bootstrap/github-oidc output -raw "$1"; }
gh secret   set AWS_ROLE_TO_ASSUME --body "$(tf github_oidc_role_arn)"
gh secret   set TF_STATE_BUCKET    --body "$(tf terraform_state_bucket)"
gh variable set TF_STATE_KEY       --body "$(tf terraform_state_key)"
gh variable set AWS_REGION         --body "$(tf aws_region)"
# Set additional secrets from the environment file
gh secret set -f bootstrap/github-oidc/secrets.env
