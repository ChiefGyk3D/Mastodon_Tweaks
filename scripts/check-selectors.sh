#!/usr/bin/env bash
# Guard for the Mastodon 5 CSS-module class names the overrides depend on.
#
#   scripts/check-selectors.sh                 offline (default, no network):
#       fail if overrides/*.css uses a module class that is not listed in
#       overrides/expected-selectors.txt, or if nothing was found to check.
#   scripts/check-selectors.sh --online [URL]  online (network, URL defaults to
#       https://mastodon.social): fetch /explore, download the linked
#       /packs/assets/*.css files and fail if a listed class is missing.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

allow=overrides/expected-selectors.txt
work=""
max_css_files=40

# Allowlist without comments and blank lines.
mapfile -t expected < <(grep -Ev '^[[:space:]]*(#|$)' "$allow")
((${#expected[@]} > 0)) || {
    echo "allowlist is empty: $allow" >&2
    exit 1
}

offline() {
    local found=0 fail=0 f cls
    shopt -s nullglob
    for f in overrides/*.css; do
        # Module classes look like ._<dir>_<file>__<class>.
        while IFS= read -r cls; do
            found=$((found + 1))
            if ! printf '%s\n' "${expected[@]}" | grep -Fxq -- "$cls"; then
                echo "FAIL: $f uses module class not in $allow: $cls" >&2
                fail=1
            fi
        done < <(grep -oE '\._[A-Za-z0-9]+(_[A-Za-z0-9]+)*__[A-Za-z0-9_]+' "$f" | sed 's/^\.//')
    done
    ((found > 0)) || {
        echo "FAIL: no module classes found in overrides/*.css (guard would check nothing)" >&2
        exit 1
    }
    ((fail == 0)) || exit 1
    echo "offline ok: $found module class reference(s) all allowlisted"
}

online() {
    local base="${1:-https://mastodon.social}" html n=0 cls missing=0 href url
    [[ "$base" =~ ^https://[A-Za-z0-9.-]+(:[0-9]+)?$ ]] || {
        echo "URL must look like https://host" >&2
        exit 1
    }
    work="$(mktemp -d)"
    trap 'rm -rf "${work:-}"' EXIT
    html="$work/explore.html"
    curl --fail --silent --show-error --location --proto '=https' --max-time 30 \
        --output "$html" "$base/explore"

    : >"$work/all.css"
    while IFS= read -r href; do
        n=$((n + 1))
        ((n <= max_css_files)) || break
        case "$href" in
            https://*) url="$href" ;;
            /*) url="$base$href" ;;
            *) continue ;;
        esac
        curl --fail --silent --show-error --location --proto '=https' --max-time 60 \
            "$url" >>"$work/all.css"
    done < <(grep -oE '(https://[^"]+)?/packs/assets/[^"]+\.css' "$html" | sort -u)

    ((n > 0)) || {
        echo "FAIL: no /packs/assets/*.css links found at $base/explore" >&2
        exit 1
    }
    for cls in "${expected[@]}"; do
        if grep -Fq -- ".$cls" "$work/all.css"; then
            echo "present: $cls"
        else
            echo "FAIL: missing in $base compiled CSS: $cls" >&2
            missing=1
        fi
    done
    ((missing == 0)) || exit 1
    echo "online ok: ${#expected[@]} class(es) present in $n stylesheet(s) at $base"
}

case "${1:-}" in
    "") offline ;;
    --online) online "${2:-}" ;;
    *)
        echo "usage: $0 [--online [https://host]]" >&2
        exit 2
        ;;
esac
