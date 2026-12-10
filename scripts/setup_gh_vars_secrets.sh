#!/usr/bin/env bash
# Script to set up GitHub repository variables and secrets for the ha-webapp project
# Usage:
#   ./setup_gh_vars_secrets.sh

set -euo pipefail # Exit on error, unset variable, or pipe failure

cd "$(dirname "$0")/.." # Change to the root directory of the project

# Define paths for the bootstrap directory and secrets file
BOOTSTRAP_DIR="bootstrap/github-oidc"
SECRETS_FILE="$BOOTSTRAP_DIR/secrets.env"

# Check for required commands and GitHub authentication status
if ! command -v terraform >/dev/null; then
    echo "Terraform is not installed"
    exit 1
fi
if ! command -v gh >/dev/null; then
    echo "GitHub CLI is not installed"
    exit 1
fi
if ! command -v jq >/dev/null; then
    echo "jq is not installed" >&2
    exit 1
fi
gh auth status || { echo "GitHub CLI is not authenticated"; exit 1; }

# Function to get Terraform outputs from the bootstrap directory
tf() {
    terraform -chdir="$BOOTSTRAP_DIR" output -raw "$1";
}

# Retrieve Terraform outputs for GitHub repository, AWS account, OIDC role, and state configuration
# These outputs will be used to set GitHub secrets and variables
REPO="$(tf github_repository)"
ACCOUNT_ID="$(tf aws_account_id)"
ROLE_ARN="$(tf github_oidc_role_arn)"
STATE_BUCKET="$(tf application_terraform_state_bucket)"
STATE_KEY="$(tf application_terraform_state_key)"
REGION="$(tf aws_region)"
GITHUB_ENVIRONMENT="$(tf github_environment)"

# Ensure the secrets file exists and required Terraform outputs are available
if [[ ! -r "$SECRETS_FILE" ]]; then
  echo "Missing or unreadable secrets file." >&2
  exit 1
fi

if [[ -z "$REPO" || -z "$ACCOUNT_ID" || -z "$ROLE_ARN" ||
      -z "$STATE_BUCKET" || -z "$STATE_KEY" ||
      -z "$REGION" ]]; then
  echo "Missing required bootstrap outputs." >&2
  exit 1
fi

# Extract the recipient map without the variable name.
recipients=$(awk '
  /^TF_VAR_NOTIFICATION_RECIPIENTS=/ {
    count++
    entry = substr($0, length("TF_VAR_NOTIFICATION_RECIPIENTS=") + 1)
  }
  END {
    if (count != 1) {
      print "ERROR: Expected exactly one TF_VAR_NOTIFICATION_RECIPIENTS entry." > "/dev/stderr"
      exit 1
    }
    print entry
  }
' "$SECRETS_FILE")

if [[ "$recipients" == \'*\' ]]; then
  recipients="${recipients:1:-1}"
fi

if ! jq -e -s '
  length == 1 and
  (.[0] | type == "object" and length > 0 and
    all(.[]; type == "string" and length > 0 and
      (contains("\n") or contains("\r") | not)))
' <<< "$recipients" > /dev/null 2>&1; then
  echo "ERROR: TF_VAR_NOTIFICATION_RECIPIENTS must be a non-empty JSON object of non-empty strings without newlines." >&2
  exit 1
fi

# Verify that the GitHub repository exists and is accessible
gh repo view "$REPO" >/dev/null

#Verify that the GitHub environment exists
gh api repos/"$REPO"/environments --jq '.environments[] | select(.name == "'"$GITHUB_ENVIRONMENT"'")' >/dev/null
if [[ $? -ne 0 ]]; then
  echo "ERROR: GitHub environment '$GITHUB_ENVIRONMENT' does not exist in repository '$REPO'." >&2
  exit 1
fi

# Set GitHub secrets and variables for the repository
gh secret   set AWS_ACCOUNT_ID     --repo "$REPO" --env "$GITHUB_ENVIRONMENT" --body "$ACCOUNT_ID"
gh secret   set AWS_ROLE_TO_ASSUME --repo "$REPO" --env "$GITHUB_ENVIRONMENT" --body "$ROLE_ARN"
gh secret   set TF_STATE_BUCKET    --repo "$REPO" --env "$GITHUB_ENVIRONMENT" --body "$STATE_BUCKET"
gh variable set TF_STATE_KEY       --repo "$REPO" --env "$GITHUB_ENVIRONMENT" --body "$STATE_KEY"
gh variable set AWS_REGION         --repo "$REPO" --env "$GITHUB_ENVIRONMENT" --body "$REGION"

# Set the TF_VAR_NOTIFICATION_RECIPIENTS secret for the repository
printf '%s' "$recipients" | gh secret set TF_VAR_NOTIFICATION_RECIPIENTS --repo "$REPO" --env "$GITHUB_ENVIRONMENT"

echo "SUCCESS: GitHub configuration completed for $REPO in environment $GITHUB_ENVIRONMENT."
