#!/usr/bin/env bash
set -euo pipefail

: "${GITLAB_TOKEN:?GITLAB_TOKEN required}"
: "${CI_PROJECT_PATH:?CI_PROJECT_PATH required}"
: "${CI_PROJECT_ID:?CI_PROJECT_ID required}"

need() { command -v "$1" >/dev/null 2>&1 || { echo "Missing: $1"; exit 1; }; }
need skopeo; need jq; need git; need curl

repo_root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
git config --global user.name "Mirror Bot"
git config --global user.email "mirrorbot@jlab.org"
git config --global --add safe.directory "${repo_root}"

LOCKFILES=("${repo_root}"/mirror-locks/*.lock)

total_changes=0
all_changes=()

for lockfile in "${LOCKFILES[@]}"; do
  [[ ! -f "$lockfile" ]] && continue

  echo "🔍 Checking digests in $lockfile ..."
  tmp_lock=$(mktemp "$(dirname "$lockfile")/tmp.digests.XXXXXX")
  cp "$lockfile" "$tmp_lock"

  changed=0

  while IFS= read -r line; do
    [[ -z "$line" || "$line" =~ ^# ]] && continue

    # format: full_ref@digest
    full_ref="${line%@*}"
    recorded_digest="${line#*@}"

    digest_actual=$(skopeo inspect --format '{{.Digest}}' "docker://${full_ref}" 2>/dev/null || true)
    [[ -z "$digest_actual" ]] && { echo "⚠️ Could not inspect $full_ref"; continue; }

    if [[ "$digest_actual" != "$recorded_digest" ]]; then
      echo "🔄 Digest changed for $full_ref"
      sed -i "s#${full_ref}@${recorded_digest}#${full_ref}@${digest_actual}#" "$tmp_lock"
      all_changes+=("Digest updated: ${full_ref}@${digest_actual}")
      changed=1
    fi
  done < "$lockfile"

  if [[ "$changed" -eq 1 ]]; then
    mv "$tmp_lock" "$lockfile"
    chmod 644 "$lockfile"
    total_changes=1
  else
    rm -f "$tmp_lock"
    echo "✅ No digest changes in $lockfile."
  fi
done

if [[ "$total_changes" -eq 0 ]]; then
  echo "✅ No upstream digest changes detected."
  exit 0
fi

branch="update/alma-digests-$(date +%Y%m%d)"
git -C "$repo_root" checkout -b "$branch"
git -C "$repo_root" add mirror-locks/
git -C "$repo_root" commit -m "chore: update AlmaLinux digests ($(date +%F))"
git -C "$repo_root" push "https://oauth2:${GITLAB_TOKEN}@code.jlab.org/${CI_PROJECT_PATH}.git" "$branch"

mr_body="Upstream digest changes detected:%0A%0A"
for c in "${all_changes[@]}"; do
  mr_body+="- ${c}%0A"
done

curl --request POST \
     --header "PRIVATE-TOKEN: ${GITLAB_TOKEN}" \
     --data "source_branch=${branch}" \
     --data "target_branch=main" \
     --data "title=chore: Update AlmaLinux digests ($(date +%F))" \
     --data "description=${mr_body}" \
     "https://code.jlab.org/api/v4/projects/${CI_PROJECT_ID}/merge_requests"

echo "✅ Merge request created for digest updates."
