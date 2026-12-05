#!/usr/bin/env bash
# Print the commit SHA a tag of the tracked upstream resolves to, nothing else.
# Annotated tags are dereferenced until the object is a commit.
# Usage: scripts/resolve-tag.sh <tag>. Needs gh (GH_TOKEN in CI).
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$(jq -er '.repo' "$root/upstream.json")"
tag="${1:?usage: resolve-tag.sh <tag>}"

[[ "$tag" =~ ^[0-9]+\.[0-9]+\.[0-9]+-[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || {
    echo "bad tag: $tag" >&2
    exit 1
}

read -r type sha < <(gh api "repos/${repo}/git/ref/tags/${tag}" --jq '[.object.type, .object.sha] | @tsv')
# An annotated tag may point at another tag; a few hops at most.
for _ in 1 2 3 4 5; do
    [[ "$type" == "tag" ]] || break
    read -r type sha < <(gh api "repos/${repo}/git/tags/${sha}" --jq '[.object.type, .object.sha] | @tsv')
done
[[ "$type" == "commit" && "$sha" =~ ^[0-9a-f]{40}$ ]] || {
    echo "tag $tag does not resolve to a commit" >&2
    exit 1
}
printf '%s\n' "$sha"
