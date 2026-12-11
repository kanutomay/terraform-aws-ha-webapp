#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
tmp="$(mktemp -d)"
mkdir -p "$tmp/scripts" "$tmp/bootstrap/github-oidc" "$tmp/bin"
cleanup() {
  rm -f "$tmp/scripts/setup_gh_vars_secrets.sh" "$tmp/bootstrap/github-oidc/secrets.env" \
    "$tmp/bin/terraform" "$tmp/bin/gh" "$tmp/secret" "$tmp/gh-calls" "$tmp/workflow-step"
  rmdir "$tmp/scripts" "$tmp/bootstrap/github-oidc" "$tmp/bootstrap" "$tmp/bin" "$tmp"
}
trap cleanup EXIT

cp "$root/scripts/setup_gh_vars_secrets.sh" "$tmp/scripts/"
cat > "$tmp/bin/terraform" <<'EOF'
#!/usr/bin/env bash
printf 'test-value'
EOF
cat > "$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$GH_CALLS"
if [[ "$1 $2 $3" == "secret set TF_VAR_NOTIFICATION_RECIPIENTS" ]]; then
  if [[ $# -ne 7 || "$4" != "--repo" || "$6" != "--env" ]]; then
    echo "Expected repository and environment options with the secret value on stdin." >&2
    exit 1
  fi
  cat > "$GH_SECRET"
fi
EOF
chmod +x "$tmp/bin/terraform" "$tmp/bin/gh"
export PATH="$tmp/bin:$PATH" GH_CALLS="$tmp/gh-calls" GH_SECRET="$tmp/secret"

awk '
  /^[[:space:]]*id: validate_and_mask_emails$/ { step = 1; next }
  step && /^[[:space:]]*run: \|$/ { run = 1; next }
  run && /^      - name:/ { exit }
  run { sub(/^          /, ""); print }
' "$root/.github/workflows/terraform-plan.yml" > "$tmp/workflow-step"
test -s "$tmp/workflow-step"

valid='{"operations":"ops%tag@company.test","alerts":"a=b@company.test"}'
printf 'TF_VAR_NOTIFICATION_RECIPIENTS=%s\n' "$valid" > "$tmp/bootstrap/github-oidc/secrets.env"
bash "$tmp/scripts/setup_gh_vars_secrets.sh" > /dev/null
test "$(cat "$tmp/secret")" = "$valid"
printf "TF_VAR_NOTIFICATION_RECIPIENTS='%s'\n" "$valid" > "$tmp/bootstrap/github-oidc/secrets.env"
bash "$tmp/scripts/setup_gh_vars_secrets.sh" > /dev/null
test "$(cat "$tmp/secret")" = "$valid"
output=$(TF_VAR_NOTIFICATION_RECIPIENTS="$valid" bash "$tmp/workflow-step")
expected=$(printf '%s\n' '::add-mask::ops%25tag@company.test' '::add-mask::a=b@company.test')
test "$output" = "$expected"

for invalid in \
  '[]' '{}' "'{}'" '{"empty":""}' '{"number":42}' \
  '{"newline":"a\nb"}' '{"return":"a\rb"}' \
  '{"valid":"a@company.test"} {}' 'not-json'; do
  : > "$tmp/gh-calls"
  printf 'TF_VAR_NOTIFICATION_RECIPIENTS=%s\n' "$invalid" > "$tmp/bootstrap/github-oidc/secrets.env"
  if bash "$tmp/scripts/setup_gh_vars_secrets.sh" > /dev/null 2>&1; then
    echo "Setup accepted an invalid recipient map." >&2
    exit 1
  fi
  if grep -Eq '^(secret|variable) set ' "$tmp/gh-calls"; then
    echo "Setup changed GitHub settings for an invalid recipient map." >&2
    exit 1
  fi
  if TF_VAR_NOTIFICATION_RECIPIENTS="$invalid" bash "$tmp/workflow-step" > /dev/null 2>&1; then
    echo "Workflow accepted an invalid recipient map." >&2
    exit 1
  fi
done

printf 'TF_VAR_NOTIFICATION_RECIPIENTS=%s\nTF_VAR_NOTIFICATION_RECIPIENTS=%s\n' \
  "$valid" "$valid" > "$tmp/bootstrap/github-oidc/secrets.env"
if bash "$tmp/scripts/setup_gh_vars_secrets.sh" > /dev/null 2>&1; then
  echo "Setup accepted duplicate recipient entries." >&2
  exit 1
fi

echo "Recipient setup and workflow tests passed."
