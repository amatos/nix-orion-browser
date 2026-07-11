{
  lib,
  stdenv,
  fetchurl,
  makeDesktopItem,
  writeShellScriptBin,
  symlinkJoin,
}:

let
  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  inherit (sources) version appId;

  bundle = fetchurl {
    inherit (sources.${stdenv.hostPlatform.system}) url hash;
  };

  icon = fetchurl {
    inherit (sources.icon) url hash;
  };

  # Orion has no first-party Nix/AppImage/deb/rpm release for Linux — Kagi
  # ships only a standalone .flatpak bundle (not published on Flathub), so
  # the bundle itself is hash-pinned at build time here but actually
  # installing it into the user's Flatpak store still requires network
  # access on first launch (Flatpak has no offline "install into the Nix
  # store" mode). flathub is added as a remote because the bundle's runtime
  # dependency (org.gnome.Platform or similar) is only available there, even
  # though Orion itself is not.
  launcher = writeShellScriptBin "orion-browser" ''
    set -euo pipefail
    flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

    installed_version=$(flatpak list --user --app --columns=application,version 2>/dev/null \
      | awk -v id="${appId}" '$1 == id { print $2 }')

    if [ -z "$installed_version" ]; then
      flatpak install --user --noninteractive --assumeyes "${bundle}"
    elif [ "$installed_version" != "${version}" ]; then
      flatpak install --user --noninteractive --assumeyes --reinstall "${bundle}"
    fi

    exec flatpak run --user "${appId}" "$@"
  '';

  desktopItem = makeDesktopItem {
    name = "orion-browser";
    exec = "orion-browser %U";
    icon = "orion-browser";
    desktopName = "Orion";
    genericName = "Web Browser";
    comment = "Orion Browser (Flatpak, installed to the user's Flatpak store on first launch)";
    categories = [
      "Network"
      "WebBrowser"
    ];
  };
in
symlinkJoin {
  name = "orion-browser-${version}";
  paths = [
    launcher
    desktopItem
  ];
  postBuild = ''
    install -Dm444 ${icon} $out/share/icons/hicolor/256x256/apps/orion-browser.png
  '';
  meta = {
    description = "Launcher for Kagi's Orion Browser, installed via Flatpak on first run";
    homepage = "https://orionbrowser.com";
    license = lib.licenses.unfree; # Orion itself is proprietary; this wrapper is not
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "orion-browser";
  };
}
