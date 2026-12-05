#!/usr/bin/env bash
# Print the newest stable Mastodon 5 tag of the tracked upstream, nothing else.
# Stable = release is not a pre-release and the tag major is 5 (Mastodon 4
# releases are tagged in the same repository). Needs GH_TOKEN or gh auth in CI.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$(jq -er '.repo' "$root/upstream.json")"

# The releases API lists newest first; sort by publish date to be sure.
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    json="$(gh api "repos/${repo}/releases?per_page=100")"
else
    json="$(curl --fail --silent --show-error --max-time 30 --proto '=https' \
        -H 'Accept: application/vnd.github+json' \
        "https://api.github.com/repos/${repo}/releases?per_page=100")"
fi

tag="$(jq -r '
    [ .[]
      | select(.prerelease == false and .draft == false)
      | select(.tag_name | test("^5\\.[0-9]+\\.[0-9]+-[0-9]{4}-[0-9]{2}-[0-9]{2}$"))
    ] | sort_by(.published_at) | last | .tag_name // empty' <<<"$json")"

[[ -n "$tag" ]] || {
    echo "no stable Mastodon 5 release found" >&2
    exit 1
}
printf '%s\n' "$tag"
