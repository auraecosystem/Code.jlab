#!/usr/bin/env bash
set -euo pipefail

: "${LOCKFILE:=mirror-locks/images.lock}"
: "${GITLAB_TOKEN:?GITLAB_TOKEN required}"
: "${CI_PROJECT_PATH:?CI_PROJECT_PATH required}"

TMP_LOCK=$(mktemp)
cp "$LOCKFILE" "$TMP_LOCK"

CHANGED=0

echo "Checking upstream digests..."
while IFS= read -r line; do
  [[ -z "$line" || "$line" =~ ^# ]] && continue
  IFS='=' read -r source_ref tag <<<"$line"
  digest_expected="${source_ref##*@}"
  source_no_digest="${source_ref%@*}"

  echo "Inspecting upstream $source_no_digest ..."
  digest_actual=$(skopeo inspect --format '{{.Digest}}' "docker://$source_no_digest" || true)

  if [[ -z "$digest_actual" ]]; then
    echo "⚠️ Could not inspect $source_no_digest"
    continue
  fi

  if [[ "$digest_actual" != "$digest_expected" ]]; then
    echo "🔄 Digest changed for $source_no_digest"
    CHANGED=1
    sed -i "s#${source_no_digest}@${digest_expected}#${source_no_digest}@${digest_actual}#" "$TMP_LOCK"
  fi
done < "$LOCKFILE"

if [[ "$CHANGED" -eq 0 ]]; then
  echo "✅ No upstream changes detected."
  exit 0
fi

BRANCH="update/mirror-locks-$(date +%Y%m%d)"
git config --global user.name "Mirror Bot"
git config --global user.email "mirrorbot@jlab.org"

git checkout -b "$BRANCH"
mv "$TMP_LOCK" "$LOCKFILE"
git add "$LOCKFILE"
git commit -m "chore: update image digests ($(date +%F))"
git push "https://${GITLAB_TOKEN}@code.jlab.org/${CI_PROJECT_PATH}.git" "$BRANCH"

echo "📦 Created branch $BRANCH with updated lockfile."

# Create MR via GitLab API
curl --request POST \
     --header "PRIVATE-TOKEN: ${GITLAB_TOKEN}" \
     --data "source_branch=${BRANCH}" \
     --data "target_branch=main" \
     --data "title=chore: Update mirror lockfile ($(date +%F))" \
     "https://code.jlab.org/api/v4/projects/${CI_PROJECT_ID}/merge_requests"

echo "✅ Merge request created for updated lockfile."
