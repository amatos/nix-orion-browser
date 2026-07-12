# CLAUDE.md

This file provides guidance to Claude Code when working with code in this
repository.

## Project purpose

A NixOS flake that packages Orion Browser (Kagi, proprietary, WebKit-based)
for Linux. Orion ships no first-party AppImage/deb/rpm on Linux — only a
standalone `.flatpak` bundle not published on Flathub — so this flake
hash-pins that bundle at build time and wraps it in a launcher that installs
it into the user's Flatpak store on first run. Consumed by `nixie`
(`github:amatos/nixie`) on the `gammu` host via `nixosModules.default`, but
usable standalone by anyone with NixOS + Flatpak.

## Layout

- `flake.nix` — exposes `packages.<system>.default` and `nixosModules.default`
- `package.nix` — the derivation: `fetchurl` for the bundle + icon (both
  hash-pinned), a `writeShellScriptBin` launcher, a desktop entry, joined via
  `symlinkJoin`
- `sources.json` — single source of truth for `version`, `appId`, and the
  per-system bundle `url`/`hash`, plus the icon `url`/`hash`
- `modules/default.nix` — `services.orion-browser.enable`; turns on
  `services.flatpak` and adds the package to `environment.systemPackages`
- `.github/workflows/update-orion.yml` — daily cron that resolves
  `latest.flatpak`, and if the version changed, hashes both platform
  bundles and opens a PR updating `sources.json` (see below)

## Conventions

- Bump releases by editing `sources.json` only — never hardcode
  version/URL/hash elsewhere. See README.md "Updating to a new Orion release"
  for the exact steps (`nix-prefetch-url` + `nix hash to-sri`); the daily
  `update-orion.yml` workflow automates that exact procedure and opens a PR
  rather than pushing to `main` directly, since CI has no GPG key to sign a
  commit with — merging the PR through the GitHub UI produces a
  GitHub-signed merge commit instead, satisfying the signed-commits
  requirement below without exposing a signing key to CI. The aarch64 URL is
  derived by string substitution on the resolved x86_64 URL (no independent
  "latest" alias exists for it) and verified with a HEAD request before
  being trusted. Merging the PR does not tag a release or touch
  `CHANGELOG.md` — both remain manual, signed steps per "Releases" below.
- Pin bundle URLs to the versioned filename on `cdn.kagi.com`
  (`oriongtk.<version>.flatpak`), not the `latest.flatpak` alias — the alias
  is useful only for *discovering* the current version's real URL, not as a
  stable fetch target for a hash-pinned derivation.
- The launcher's `flatpak install`/`flatpak run` invocations are `--user`
  scoped intentionally — no system-wide Flatpak install, so no root/polkit
  prompt is needed at first launch.
- Releases are tagged with the upstream Orion version they package (e.g.
  `0.3.0`), not CalVer — this repo tracks a single upstream artifact, so its
  version should say which one, not when it was cut. Tags are GPG-signed
  (`git tag -s <version> -m "Release <version>"`); commits are Conventional
  Commits, GPG-signed.

## Before making changes

- If a change is Orion-version-specific, it almost certainly only touches
  `sources.json`.
- If a change is about *how* installation/launch works, it's in
  `package.nix`'s `launcher` script.
- If a change is about how the NixOS option surface looks, it's in
  `modules/default.nix` — keep it a single `enable` toggle rather than
  growing bespoke options until a real second consumer needs one.
