#!/usr/bin/env bash
set -euo pipefail
REGISTRY="codecr.jlab.org"
REPO="scicomp/software/jlab-container-docs/almalinux-9-base"
CREDS="username:token"

RED=$'\033[1;31m'; GREEN=$'\033[1;32m'; YELLOW=$'\033[1;33m'; BLUE=$'\033[1;34m'; NC=$'\033[0m'

total_repo_bytes=0

echo "${BLUE}🔍 Listing all tags for ${REGISTRY}/${REPO}${NC}"
mapfile -t TAGS < <(skopeo list-tags --creds "$CREDS" --tls-verify=true \
  "docker://${REGISTRY}/${REPO}" | jq -r '.Tags[]' | sort -V)

for tag in "${TAGS[@]}"; do
  echo "${BLUE}-------------------------------------------------${NC}"
  echo "${BLUE}🧩 Tag: ${tag}${NC}"

  raw=$(skopeo inspect --raw --creds "$CREDS" --tls-verify=true \
        "docker://${REGISTRY}/${REPO}:${tag}" 2>/dev/null || true)
  [[ -z "$raw" ]] && { echo "${YELLOW}⚠️  Skipping ${tag}${NC}"; continue; }

  mediaType=$(echo "$raw" | jq -r '.mediaType // empty')
  tag_bytes=0

  if [[ "$mediaType" == "application/vnd.docker.distribution.manifest.list.v2+json" ]]; then
    # write digests to a temp file so the while loop isn't in a subshell
    mapfile -t DIGESTS < <(echo "$raw" | jq -r '.manifests[].digest')
    for digest in "${DIGESTS[@]}"; do
      [[ -z "$digest" ]] && continue
      size=$(skopeo inspect --creds "$CREDS" --tls-verify=true \
               "docker://${REGISTRY}/${REPO}@${digest}" \
               | jq '[.LayersData[].Size] | add')
      printf "   %s = %d MB\n" "$digest" "$((size / 1024 / 1024))"
      (( tag_bytes += size ))
    done
  elif [[ "$mediaType" == "application/vnd.docker.distribution.manifest.v2+json" ]]; then
    size=$(echo "$raw" | jq '[.layers[].size] | add')
    printf "   single manifest = %d MB\n" "$((size / 1024 / 1024))"
    (( tag_bytes += size ))
  else
    echo "${YELLOW}⚠️  Unknown media type: ${mediaType}${NC}"
    continue
  fi

  printf "${GREEN}✅ Tag %-20s total: %8d MB${NC}\n" "$tag" "$((tag_bytes / 1024 / 1024))"
  (( total_repo_bytes += tag_bytes ))
done

echo "${BLUE}=================================================${NC}"
echo "${GREEN}💾 Total compressed size for ${REPO}: $((total_repo_bytes / 1024 / 1024)) MB${NC}"
