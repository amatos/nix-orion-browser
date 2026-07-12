# Changelog

All notable changes to this project will be documented in this file.

## Unreleased

### Added

- Daily GitHub Actions workflow (`update-orion.yml`) that polls
  `latest.flatpak` and opens a PR bumping `sources.json` when Orion ships a
  new version.

---

## 0.3.0

### Added

- Initial release: `flake.nix`, `package.nix`, `sources.json`, and
  `modules/default.nix` packaging Orion Browser 0.3.0 as a hash-pinned
  Flatpak wrapper for NixOS.
