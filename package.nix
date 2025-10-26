{
  stdenv,
  lib,
  fetchFromGitHub,
  fetchYarnDeps,
  nodejs,
  electron,
  yarnConfigHook,
  yarnBuildHook,
  copyDesktopItems,
  makeWrapper,
  autoPatchelfHook,
  makeDesktopItem,
  nix-update-script,
  ffmpeg,
  libGL,
  libxkbcommon,

  systemdLibs,
  libappindicator-gtk3,
  libnotify,
  libdbusmenu,
  pipewire,
  xdg-utils,
  wayland,

  alsa-lib,
  mesa,
  xorg,
  nss,
  nspr,

# https://github.com/zidoro/pomatez/blob/df795346e7140a65ea35fe71afde49522825dccf/.github/workflows/build-tauri.yml#L63C46-L63C46
# libwebkit2gtk-4.1
# build-essential
# curl
# wget
# file
# libssl-dev
# libgtk-3-dev
# libayatana-appindicator3-dev
# librsvg2-dev
# javascriptcoregtk-4.1
# libglib2.0-dev
}:
# let
#   electron = electron_37; # XXX: unpin?
# in

# ---------------------- status ----------------------
# (2025-10-25 17:06)
# I'm not sure how to do installPhase for electron app.
# An unanswered question what to copy from ./dist, and if I should copy all .so files
#  https://github.com/NixOS/nixpkgs/issues/104340#issuecomment-2930643535
# Then I'm not supposed to use autopatchelfhook ig?
#
# cp -r ./* "$out/share/pomatez"
# vs
# cp -r ./* "$out/lib/pomatez"
# ?
# looking at vscode, it installs it in $out/lib/vscode
#
# Another thing left TODO is ./dist/*-unpacked pointing to 2 builds. Only 1 build should be done, for current arch only.
#
# There's an error with
#  there's fix here to add stdenv.cc.cc to path, but it doesnt' work :(
#  https://github.com/NixOS/nixpkgs/pull/76558
#
# Same issue here:
#  https://github.com/electron/electron/issues/19614
#   VM11 sandbox_bundle.js:2885 Unable to load preload script: src/preload/script.js
#   (anonymous) @ VM11 sandbox_bundle.js:2885
#   VM11 sandbox_bundle.js:2886 Error: module not found: rxjs
#
# From https://www.electronjs.org/docs/latest/tutorial/tutorial-preload:
# > From Electron 20 onwards, preload scripts are sandboxed by default and no longer have access to a full Node.js environment.
# > Practically, this means that you have a polyfilled require function that only has access to a limited set of APIs.
# So thi makes sense why it no longer works, as upstream uses electron ~13
# HMM so maybe explicitly disable sandbox?
# edit (2025-10-26 12:39): ALRIGHT !! MANAGED TO FIX IT, by enabling node_integration. There has to be a better way tho...
#
# It's prob broken for all other platforms than x86_64-linux
# arch string builder in electron-builder:
#  https://github.com/electron-userland/electron-builder/blob/144c5ed2f9bdc9a811828a7be8f06658e1c28702/packages/app-builder-lib/src/platformPackager.ts#L146C48-L146C48
#  -----------------------------------------------------

# testing
#  nix run --impure --expr "((import <nixpkgs> { } ).callPackage ./package.nix { } )" --print-build-logs
#  ELECTRON_ENABLE_LOGGING=1 ./result/bin/pomatez
#  ELECTRON_IS_DEV=1

# XXX
# Package definition based on
#  https://github.com/NixOS/nixpkgs/blob/master/pkgs/by-name/en/ente-desktop/package.nix

# XXX
# nix run --impure --expr "((import <nixpkgs> { } ).callPackage ./package.nix { } )" --print-build-logs

# There are 2 versions of Pomatez: tauri and electron.
# Tauri version is still beta.

stdenv.mkDerivation (finalAttrs: {
  pname = "pomatez";
  version = "1.8.0";

  # src = fetchFromGitHub {
  #   owner = "zidoro";
  #   repo = "pomatez";
  #   fetchSubmodules = true; # XXX: remove?
  #   tag = "v${finalAttrs.version}";
  #   hash = "sha256-tmC82r7TzidXEK1i0jSWcuLa9QxgYIKjDLo3HTIbWbU=";
  # };

  patches = [
    # Ignore the freetype sources bundled as a submodule:
    # /nix/store/…-harfbuzz-7.0.0/lib/libharfbuzz.so.0: undefined reference to `FT_Get_Transform'
    # ./0001-Avoid-using-vendored-dependencies-we-have-in-nixpkgs.patch
  ];

  src = lib.cleanSource ./.;

  yarnOfflineCache = fetchYarnDeps {
    yarnLock = "${finalAttrs.src}/yarn.lock";
    # hash = "sha256-rklwR7GI5hIy8xnG+2zBhsrKak17mCefmLOqK/9VMXQ=";
    # hash = "sha256-aSIwokW7cEZoNsTUmklFsOt2WYxVCmWe93Q0jdie8xY";
    hash = "sha256-42QVqqYth8LNyfs5F/XKcxNqVV/daJs4G1nTXtSKfE4=";
    # hash = lib.fakeHash;
  };

  env.ELECTRON_SKIP_BINARY_DOWNLOAD = "1";

  nativeBuildInputs = [
    nodejs
    yarnConfigHook
    yarnBuildHook
    makeWrapper
    # autoPatchelfHook # ?
    # copyDesktopItems
  ];

  # postConfigure = ''
  #   # chmod u+w -R .

  #   # pushd ../web
  #   offlineCache=$webOfflineCache yarnConfigHook
  #   # popd

  #   cp -r ${electron.dist} ./electron_dist
  #   chmod u+w -R ./electron_dist
  # '';

  yarnBuildScript = if stdenv.hostPlatform.isDarwin then "build:mac" else "build:linux";
  yarnBuildFlags = [
    "--" # Additional 2 "--" are needed for lerna to pass the flags to electron-builder.
    "--"
    "--dir"
    "-c.electronDist=${electron.dist}"
    "-c.electronVersion=${electron.version}"
    # "-c.asarUnpack=build/preload.js"
    # "-c.asarUnpack=\"**/*.node\""
  ];

  # buildPhase = ''
  #   runHook preBuild
  #   runHook postBuild
  # '';
  # app/electron/dist/Pomatez

  #  > total 20
  #  > drwxr-xr-x 4 nixbld nixbld 4096 Oct 25 14:10 .
  #  > drwxr-xr-x 7 nixbld nixbld 4096 Oct 25 14:10 ..
  #  > -rw-r--r-- 1 nixbld nixbld 1438 Oct 25 14:10 builder-debug.yml
  #  > drwxr-xr-x 4 nixbld nixbld 4096 Oct 25 14:10 linux-arm64-unpacked
  #  > drwxr-xr-x 4 nixbld nixbld 4096 Oct 25 14:10 linux-unpacked
  #  For full logs, run:

  buildInputs = [
    # (lib.getLib ffmpeg)
    # ffmpeg
    # pomatez>     |-- libEGL.so
    # pomatez>     |-- libGLESv2.so
    # pomatez>     |-- libffmpeg.so
    # pomatez>     |-- libvk_swiftshader.so
    # pomatez>     |-- libvulkan.so.1 -> /nix/store/ywgpx2qmc55r1jvqkha2jph6xp9lw88v-vulkan-loader-1.4.321.0/lib/libvulkan.so.1

    alsa-lib
    mesa
    xorg.libXScrnSaver
    xorg.libXtst
    nss
    nspr
    stdenv.cc.cc
  ];

  # ldLibraryPath = ;

  installPhase = ''
    runHook preInstall

    # mkdir -p $out/bin

    # linux-arm64-unpacked/pomatez
    # linux-unpacked/pomatez

    cd /build/source/app/electron/dist/linux-unpacked

    # cp -r ./pomatez $out/bin/pomatez

    # for size in 16 32 48 64 72 96 128 192 256 512 1024; do
    #   mkdir -p $out/share/icons/hicolor/"$size"x"$size"/apps
    #   convert -resize "$size"x"$size" build/icon.png $out/share/icons/hicolor/"$size"x"$size"/apps/ente-desktop.png
    # done

    # icons
    # magick static/Icon.png -resize 512x512 kuro.png # original icon is 1024x1024, which isn't supported by hicolor
    # install -Dm444 kuro.png $out/share/icons/hicolor/512x512/apps/kuro.png

    mkdir -p $out/share/pomatez
    # mkdir -p $out/lib/pomatez
    cp -r ./* $out/share/pomatez
    # cp -r ./* "$out/lib/pomatez"
    # cp -r {resources,resources.pak,locales} $out/share/pomatez

    # ln -s $aaaaaa{vips}/bin/vips $out/share/pomatez/resources/vips
    # ln -s $aaaaaa{ffmpeg}/bin/ffmpeg $out/share/pomatez/resources/app.asar.unpacked/node_modules/ffmpeg-static/ffmpeg
    # install -vDm 644 "ardour.1"* -t "$out/share/man/man1"

    makeWrapper '${electron}/bin/electron' "$out/bin/pomatez" \
      --prefix LD_LIBRARY_PATH : "${lib.strings.makeLibraryPath finalAttrs.buildInputs}" \
      --add-flags "$out/share/pomatez/resources/app.asar" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}" \
      --set-default ELECTRON_FORCE_IS_PACKAGED 1 \
      --set-default ELECTRON_IS_DEV 0 \
      --argv0 "pomatez"

    # --inherit-argv0

    runHook postInstall
  '';

  # fixupPhase = ''
  #   runHook preFixup

  #   # patchelf --set-rpath "${ffmpeg.lib}:$(patchelf --print-rpath "$lib")" "$lib"
  #   # patchelf --set-rpath "${ffmpeg.lib}:$(patchelf --print-rpath "$lib")" $out/bin/pomatez

  #   # patchelf --set-rpath "${ffmpeg.lib}:$(patchelf --print-rpath "$lib")" $out/bin/pomatez

  #   # patchelf --set-soname libffmpeg.so $out/lib/pomatez/libffmpeg.so

  #   # --interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)"

  #   patchelf --add-rpath '$ORIGIN/../share/pomatez' $out/bin/pomatez

  #   # wrapProgram $out/bin/pomatez
  #   #   --prefix LD_LIBRARY_PATH : ${ffmpeg.lib}

  #   runHook postFixup
  # '';

  # postFixup = ''
  #   patchelf --add-rpath '$ORIGIN/../share/pomatez' $out/bin/pomatez
  # '';

  # runtimeDependencies = [
  #   ffmpeg.lib
  #   libGL
  #   libxkbcommon
  # ];

  # autoPatchelfIgnoreMissingDeps = [ "*" ];
  # appendRunpaths = [
  #   (lib.makeLibraryPath [
  #     # libGL
  #     ffmpeg
  #   ])
  #   # "${placeholder "out"}/lib/imhex/plugins"
  # ];

  # preFixup = ''
  #   # --add-needed libEGL.so.1 \
  #   patchelf --add-needed libffmpeg.so \
  #     --add-rpath ${
  #       lib.makeLibraryPath [
  #         ffmpeg
  #       ]
  #     } $out/bin/pomatez
  # '';

  # postInstall = ''
  #   mv $out/bin/cmd $out/bin/mpris-timer
  #   install -Dm644 internal/ui/res/icon.svg $out/share/icons/hicolor/scalable/apps/io.github.efogdev.mpris-timer.svg
  #   install -Dm644 misc/io.github.efogdev.mpris-timer.desktop -t $out/share/applications
  #   install -Dm644 misc/io.github.efogdev.mpris-timer.metainfo.xml -t $out/share/metainfo
  #   install -Dm644 misc/io.github.efogdev.mpris-timer.gschema.xml -t $out/share/glib-2.0/schemas
  #   glib-compile-schemas $out/share/glib-2.0/schemas
  # '';

  # # The desktop item properties should be kept in sync with data from upstream:
  # # https://github.com/zidoro/pomatez/blob/v1.8.0/snap/gui/pomatez.desktop
  # desktopItems = [
  #   (makeDesktopItem {
  #     name = "pomatez";
  #     exec = "pomatez";
  #     icon = "pomatez";
  #     desktopName = "Pomatez";
  #     genericName = "Pomodoro timer";
  #     comment = finalAttrs.meta.description;
  #     categories = [ "Office" ];
  #   })
  # ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Elegant multi-platform Pomodoro desktop app to boost your productivity.";
    homepage = "https://zidoro.github.io/pomatez/";
    changelog = "https://github.com/zidoro/pomatez/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "pomatez";
    # maintainers = with lib.maintainers; [ rszyma ]; # XXX: add to maintainers.nix
    inherit (electron.meta) platforms;
  };
})
