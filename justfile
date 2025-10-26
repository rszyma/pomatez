build:
    nix build --impure --expr "((import <nixpkgs> { } ).callPackage ./package.nix { } )" --print-build-logs

run_x11:
    # ELECTRON_IS_DEV=1
    env -u NIXOS_OZONE_WL ELECTRON_ENABLE_LOGGING=1 ./result/bin/pomatez --trace-warnings --no-sandbox

run_wayland:
    env NIXOS_OZONE_WL=1 ELECTRON_ENABLE_LOGGING=1 ./result/bin/pomatez --trace-warnings