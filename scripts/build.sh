#!/usr/bin/env bash
# Rebuild the two root stylesheets from the tag pinned in upstream.json plus
# the override blocks in overrides/. Network: one download from
# raw.githubusercontent.com, pinned to the tag.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

repo="$(jq -er '.repo' upstream.json)"
tag="$(jq -er '.tag' upstream.json)"
dist="$(jq -er '.dist' upstream.json)"
sha="$(jq -er '.sha // empty' upstream.json)" || sha=""

# Values go into a URL: allow only plain characters.
[[ "$repo" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || {
    echo "bad repo in upstream.json" >&2
    exit 1
}
[[ "$tag" =~ ^5\.[0-9]+\.[0-9]+-[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || {
    echo "bad tag in upstream.json (stable Mastodon 5 only, e.g. 5.0.0-2026-12-02): $tag" >&2
    exit 1
}
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || {
    echo "upstream.json has no valid commit sha (run scripts/resolve-tag.sh <tag>)" >&2
    exit 1
}
[[ "$dist" =~ ^[A-Za-z0-9._/-]+$ && "$dist" != *..* ]] || {
    echo "bad dist path in upstream.json" >&2
    exit 1
}

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

url="https://raw.githubusercontent.com/${repo}/${sha}/${dist}"
curl --fail --silent --show-error --location --proto '=https' \
    --max-time 60 --retry 2 --output "$work/upstream.css" "$url"

[[ -s "$work/upstream.css" ]] || {
    echo "downloaded file is empty: $url" >&2
    exit 1
}
head -n 1 "$work/upstream.css" | grep -Eq '^/\* Mastodon Bird UI v[^ ]+ - https://' || {
    echo "missing Bird UI header comment: $url" >&2
    exit 1
}

build() {
    # upstream, one blank line, then our override block
    {
        cat "$work/upstream.css"
        printf '\n'
        cat "$1"
    } >"$work/$2"
    mv "$work/$2" "$2"
}

build overrides/toot_posting.css mastodon_server_toot_posting.css
build overrides/lgbt.css mastodon_server_appearance_lgbt.css
echo "built from ${repo}@${tag} (${sha})"
