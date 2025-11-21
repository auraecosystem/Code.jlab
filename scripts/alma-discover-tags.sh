#!/usr/bin/env bash
set -euo pipefail

: "${GITLAB_TOKEN:?GITLAB_TOKEN required}"
: "${CI_PROJECT_PATH:?CI_PROJECT_PATH required}"
: "${CI_PROJECT_ID:?CI_PROJECT_ID required}"

WATCH_REPOS=(
  "almalinux/9-base"
)

declare -A TAG_PATTERNS
TAG_PATTERNS["almalinux/9-base"]='^9\.([5-9]|[1-9][0-9]+)-[0-9]{8}$'
#TAG_PATTERNS["almalinux/9-base"]='^(9\.[5-9]|9\.[1-9][0-9]+)(-[0-9]{8})?$'
#TAG_PATTERNS["almalinux/9-base"]='^9\.([5-9]|[1-9][0-9]+)$'

need() { command -v "$1" >/dev/null 2>&1 || { echo "Missing: $1"; exit 1; }; }
need skopeo; need jq; need grep; need sort; need git; need curl

repo_root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
mkdir -p "${repo_root}/mirror-locks"
git config --global user.name "Mirror Bot"
git config --global user.email "mirrorbot@jlab.org"
git config --global --add safe.directory "${repo_root}"

total_changes=0
all_added_tags=()

for repo in "${WATCH_REPOS[@]}"; do
  echo "🔍 Checking $repo for new tags ..."
  lockfile="${repo_root}/mirror-locks/${repo//\//-}.lock"
  touch "$lockfile"

  tmp_lock=$(mktemp "$(dirname "$lockfile")/tmp.${repo//\//_}.XXXXXX")
  cp "$lockfile" "$tmp_lock"

  pattern="${TAG_PATTERNS[$repo]}"
  tags=$(skopeo list-tags "docker://$repo" | jq -r '.Tags[]' \
         | grep -E "$pattern" | sort -V || true)

  changed=0
  added_tags=()

  for tag in $tags; do
    full_ref="docker.io/${repo}:${tag}"
    if grep -q "^${full_ref}@" "$tmp_lock"; then
      continue
    fi
    echo "🆕 Found new tag $full_ref"
    digest=$(skopeo inspect --format '{{.Digest}}' "docker://$full_ref" 2>/dev/null || true)
    [[ -z "$digest" ]] && { echo "⚠️  Could not fetch digest for $full_ref"; continue; }
    echo "${full_ref}@${digest}" >> "$tmp_lock"
    added_tags+=("${full_ref}@${digest}")
    changed=1
  done

  if [[ "$changed" -eq 1 ]]; then
    mv "$tmp_lock" "$lockfile"
    chmod 644 "$lockfile"
    all_added_tags+=("${added_tags[@]}")
    total_changes=1
  else
    rm -f "$tmp_lock"
    echo "✅ No new tags detected for $repo."
  fi
done

if [[ "$total_changes" -eq 0 ]]; then
  echo "✅ No new tags detected in any repository."
  exit 0
fi

branch="update/new-minor-all-$(date +%Y%m%d)"

# Check if the branch already exists remotely
if git ls-remote --exit-code --heads "https://oauth2:${GITLAB_TOKEN}@code.jlab.org/${CI_PROJECT_PATH}.git" "$branch" >/dev/null 2>&1; then
  echo "⚠️ Branch $branch already exists, pulling latest."
  git fetch origin "$branch"
  git switch "$branch" || git checkout -b "$branch" "origin/$branch"
  git pull --rebase origin "$branch" || true
else
  echo "📦 Creating new branch $branch"
  git switch -c "$branch"
fi

git add mirror-locks/
git commit -m "chore: add new AlmaLinux tags ($(date +%F))" || echo "No changes to commit"
git push "https://oauth2:${GITLAB_TOKEN}@code.jlab.org/${CI_PROJECT_PATH}.git" "$branch" --force-with-lease

mr_body="New AlmaLinux tags detected and added to lockfiles:%0A%0A"
for t in "${all_added_tags[@]}"; do
  mr_body+="- ${t}%0A"
done

curl --request POST \
     --header "PRIVATE-TOKEN: ${GITLAB_TOKEN}" \
     --data "source_branch=${branch}" \
     --data "target_branch=main" \
     --data "title=chore: Add new AlmaLinux tags ($(date +%F))" \
     --data "description=${mr_body}" \
     "https://code.jlab.org/api/v4/projects/${CI_PROJECT_ID}/merge_requests"

echo "✅ Merge request created for combined updates."
