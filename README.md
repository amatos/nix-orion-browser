# nix-orion-browser

> [!WARNING]
> **Retired.** Kagi stopped work on Orion for Linux. The last update came
> out on October 2, 2026. Security holes in the pinned `0.3.0` bundle will
> not get fixed. Kagi posted the code as a
> [public archive](https://github.com/kagisearch/orion-linux). No one
> maintains this flake, and the repository is archived. Don't use it.

A Nix flake that packages [Orion Browser](https://orionbrowser.com) (Kagi's
WebKit-based browser) for NixOS.

Orion has no first-party Linux release beyond a standalone `.flatpak` bundle
— it isn't on Flathub, and there is no AppImage, `.deb`, or `.rpm`. This flake
fetches that bundle with a pinned hash (reproducible, verified at build time)
and wraps it in a launcher that installs it into the user's Flatpak store on
first run.

Orion for Linux is still early beta software from Kagi; expect rough edges
unrelated to this packaging.

## Usage

As a NixOS module (recommended — also enables `services.flatpak`):

```nix
{
  inputs.orion-browser.url = "github:amatos/nix-orion-browser";

  outputs = { nixpkgs, orion-browser, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [
        orion-browser.nixosModules.default
        {
          services.orion-browser.enable = true;
        }
      ];
    };
  };
}
```

Or just the package, if you already manage Flatpak yourself:

```nix
environment.systemPackages = [ orion-browser.packages.${system}.default ];
```

Either way, `services.flatpak.enable = true;` (and a portal —
`xdg.portal.enable = true;`, already on by default with most desktop
environments) must be active for the launcher to work.

## How it works

- `sources.json` pins the exact bundle URL + sha256 hash per architecture,
  plus the app's Flatpak ref (`com.kagi.OrionGtk`) and upstream version string.
- `package.nix` fetches the bundle and the app icon via `fetchurl` (hash
  verified, reproducible), and builds a small launcher script + desktop entry.
- The launcher adds the `flathub` remote (needed for the app's runtime
  dependency, even though Orion itself isn't published there), then installs
  the pinned bundle into the user's Flatpak store if missing or out of date,
  and execs `flatpak run --user com.kagi.OrionGtk`.
- Actually *installing* the bundle still requires network access on first
  launch — Flatpak has no fully-offline "install into the Nix store" mode —
  but the bundle content itself is hash-pinned Nix input, not a live download
  at install time.

## Updating to a new Orion release

A daily GitHub Actions workflow (`.github/workflows/update-orion.yml`) does
this automatically and opens a PR when a new version is detected. The steps
below are for a manual update (e.g. to fix a bad automated bump).

1. Find the new version's download URLs from
   <https://orionbrowser.com/platforms/linux> (or `curl -sIL
   https://orionbrowser.com/download/latest.flatpak` to resolve the current
   redirect target on `cdn.kagi.com`).
2. `nix-prefetch-url --type sha256 <url>` for both `x86_64-linux` and
   `aarch64-linux`, then `nix hash to-sri --type sha256 <hash>` to convert.
3. Update `version`, `url`, and `hash` for both platforms in `sources.json`.
