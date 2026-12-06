# Mastodon Tweaks (Custom Bird UI Variants)

Custom server CSS variants based on Mastodon Bird UI 5.0.0 (for Mastodon 5).

This repository contains two maintained custom stylesheets:

- `mastodon_server_toot_posting.css`
- `mastodon_server_appearance_lgbt.css`

Both are rebased to Mastodon Bird UI 5.0.0-2026-12-02 (`dist/mastodon-bird-ui.css`). Mastodon 4 servers: use the previous commit (4.0.0 base).

## What Is Included

### 1) `mastodon_server_toot_posting.css`

Base:
- Mastodon Bird UI 5.0.0-2026-12-02 (`dist/mastodon-bird-ui.css`)

Custom overrides preserved:
- Hides advanced UI elephant mascot panel (`.drawer__inner__mastodon`)
- Custom publish text on the composer Publish button and sidebar New Post button: `Toot! 🐘💨`

Mastodon 5 note: the old `.compose-form__submit` selectors are gone. The overrides now use Mastodon 5's build-stable CSS module class names, checked 2026-12-03 against the compiled CSS served by a public Mastodon 5.0.0 server, rendered in a browser on a page mirroring the Button markup from the v5.0.0 source. Not yet checked inside the full app on a live instance.

### 2) `mastodon_server_appearance_lgbt.css`

Base:
- Mastodon Bird UI 5.0.0-2026-12-02 (`dist/mastodon-bird-ui.css`)

Custom overrides preserved:
- Custom publish text on the composer Publish button and sidebar New Post button: `Toot!`


## Why The New Files Are Smaller

The previous files contained duplicated legacy theme blocks. During migration, each file was rebuilt from a single clean 4.0.0 base and custom overrides were re-applied at the end.

## How Updates Work

The two stylesheets are generated, not hand-edited:

- `upstream.json` pins the tracked Bird UI release tag (stable, Mastodon 5 only) and the commit SHA that tag resolved to. The pin is a commit SHA: `build.sh` downloads by SHA, so a moved tag cannot change the build.
- `overrides/toot_posting.css` and `overrides/lgbt.css` hold our override blocks.
- `scripts/build.sh` downloads `dist/mastodon-bird-ui.css` for the pinned tag and writes each root stylesheet as upstream plus its override block. CI rebuilds and fails on any difference from the committed files.
- `scripts/check-selectors.sh` checks that the Mastodon 5 module class names the overrides rely on are allowlisted (`overrides/expected-selectors.txt`). With `--online [URL]` it also checks them against the compiled CSS of a live server (default `https://mastodon.social`).
- `.github/workflows/upstream-sync.yml` calls the GYST reusable upstream sync workflow, pinned at v1.43.0, weekly. It records each new stable release on `upstream-seen` and holds it for 7 days from first sight before opening a pull request `Update Bird UI to <tag>` with the rebuilt files. Protect the `upstream-seen` branch: `require-protected-record` defaults to true, so an unprotected or missing branch is recorded and held but no pull request opens until it is protected.
- To bump by hand: set `tag` in `upstream.json` and its `sha` (`scripts/resolve-tag.sh <tag>`), run `scripts/build.sh`, then paste the file into Admin > Appearance > Custom CSS.

Pull requests opened with the built-in `GITHUB_TOKEN` do not trigger other workflows, so the required checks may not start on the sync PR. The simplest fix: close and reopen the pull request by hand. No personal access token is used on purpose.

## Install On Mastodon Server

1. In Mastodon Admin, open Appearance settings:
- `https://<your-instance>/admin/settings/appearance`

2. Choose the variant you want from this repo.

3. Copy the full CSS contents and paste into Custom CSS.

4. Save and hard refresh browser cache.

## Suggested Variant Use

- Use `mastodon_server_toot_posting.css` if you want the elephant-fart publish label and hidden advanced UI elephant panel.
- Use `mastodon_server_appearance_lgbt.css` if you want the simpler `Toot!` publish label variant.

## Rollback

If needed, restore previous files from backups:

- `mastodon_server_toot_posting.css.bak-3.0.0`
- `mastodon_server_appearance_lgbt.css.bak-1.5.7rc1`

## Upstream Reference

Official upstream project:
- https://github.com/ronilaukkarinen/mastodon-bird-ui

For dark default styling, upstream recommends `dist/mastodon-bird-ui.css`.
