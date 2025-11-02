#!/usr/bin/env bash
set -euo pipefail

: "${LOCKFILE:=mirror-locks/images.lock}"
: "${GITLAB_TOKEN:?GITLAB_TOKEN required}"
: "${CI_PROJECT_PATH:?CI_PROJECT_PATH required}"

# List of repos to monitor for new tags
WATCH_REPOS=(
  "library/almalinux"
)
TAG_PATTERN='^9\.[0-9]+$'   # Only AlmaLinux 9.x releases

TMP_LOCK=$(mktemp)
cp "$LOCKFILE" "$TMP_LOCK"

CHANGED=0
ADDED_TAGS=()

need() { command -v "$1" >/dev/null 2>&1 || { echo "Missing: $1"; exit 1; }; }
need skopeo
need jq
need grep
need sort

echo "🔍 Checking for new upstream minor tags matching $TAG_PATTERN ..."

for repo in "${WATCH_REPOS[@]}"; do
  echo "Querying tags for $repo..."
  TAGS=$(skopeo list-tags "docker://$repo" | jq -r '.Tags[]' | grep -E "$TAG_PATTERN" | sort -V || true)

  for tag in $TAGS; do
    mirror_tag="${repo##*/}-${tag}"
    if grep -q "$mirror_tag" "$TMP_LOCK"; then
      continue
    fi

    echo "🆕 Found new tag $repo:$tag"
    digest=$(skopeo inspect --format '{{.Digest}}' "docker://$repo:$tag" || true)
    if [[ -z "$digest" ]]; then
      echo "⚠️  Could not fetch digest for $repo:$tag"
      continue
    fi

    echo "$repo@$digest=$mirror_tag" >> "$TMP_LOCK"
    ADDED_TAGS+=("$repo:$tag@$digest")
    CHANGED=1
  done
done

if [[ "$CHANGED" -eq 0 ]]; then
  echo "✅ No new minor versions detected."
  exit 0
fi

BRANCH="update/new-minor-$(date +%Y%m%d)"
git config --global user.name "Mirror Bot"
git config --global user.email "mirrorbot@jlab.org"

git checkout -b "$BRANCH"
mv "$TMP_LOCK" "$LOCKFILE"
git add "$LOCKFILE"
git commit -m "chore: add new minor AlmaLinux versions ($(date +%F))"
git push "https://${GITLAB_TOKEN}@code.jlab.org/${CI_PROJECT_PATH}.git" "$BRANCH"

echo "📦 Created branch $BRANCH for new minor versions."

MR_BODY="New AlmaLinux tags detected and added to lockfile:%0A%0A"
for t in "${ADDED_TAGS[@]}"; do
  MR_BODY+="- ${t}%0A"
done

curl --request POST \
     --header "PRIVATE-TOKEN: ${GITLAB_TOKEN}" \
     --data "source_branch=${BRANCH}" \
     --data "target_branch=main" \
     --data "title=chore: Add new minor AlmaLinux versions ($(date +%F))" \
     --data "description=${MR_BODY}" \
     "https://code.jlab.org/api/v4/projects/${CI_PROJECT_ID}/merge_requests"

echo "✅ Merge request created listing new tags."
