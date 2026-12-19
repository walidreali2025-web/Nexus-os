# NEXUS OS — Phase 1 source project

**Base:** Debian 13 (Trixie), amd64, X11 + Openbox  
**Status:** Source project assembled; ISO not built or boot-tested.

NEXUS OS is a lightweight Debian live-system project. The Lite edition is designed to be tested on 2 GB RAM hardware; this is a target, not a performance guarantee. The Gaming edition adds PipeWire, Vulkan utilities, GameMode and optional desktop components.

## Project layout

- `common/`: shared package manifest, user defaults, assets and chroot hook.
- `editions/lite/`: Lite-only packages.
- `editions/gaming/`: Gaming-only packages.
- `scripts/`: deterministic asset generation and project validation.
- `build.sh`: invokes Debian `live-build` for either edition.

## Host requirements

Build on a Debian 13 amd64 host with working internet access and enough free disk space for a live-build chroot and ISO. Install:

```sh
sudo apt-get update
sudo apt-get install -y live-build debootstrap ca-certificates curl git python3 python3-pil xorriso squashfs-tools
```

The project does not install the operating system onto a physical disk. Phase 1 creates a live ISO only; an installer is intentionally not included.

## Prepare and validate

From the project directory:

```sh
chmod +x build.sh scripts/*.sh \
  common/hooks/live/0100-nexus-setup.hook.chroot \
  common/includes.chroot/etc/skel/.local/share/nexus/install-gaming-extras.sh \
  common/includes.chroot/usr/local/bin/nexus-rofi
./scripts/generate-assets.sh
./scripts/validate-project.sh
```

The validator checks file presence, shell syntax, XML well-formedness, desktop-entry fields, Rofi/Tint2 wiring, package-manifest separation and generated PNG files. It is not a substitute for `live-build` or a live VM test.

## Build an ISO

```sh
sudo ./build.sh lite
# or
sudo ./build.sh gaming
```

The build directory is `build-lite/` or `build-gaming/`; logs are written to `logs/`. On success, `SHA256SUMS.txt` is written beside the ISO.

`build.sh` deletes only the selected project's `build-<edition>/` directory before rebuilding. Keep source files outside those build directories.

## Network management in Lite

The Lite image includes NetworkManager's CLI (`nmcli`). Examples:

```sh
nmcli device status
nmcli radio wifi on
nmcli device wifi list
nmcli device wifi connect "YOUR_WIFI_NAME" password "YOUR_WIFI_PASSWORD"
```

Replace the example network name and password with your own. The Gaming edition additionally includes `nm-applet` for a graphical tray control.

## Edition notes

- Lite includes ALSA utilities and avoids the compositor and graphical NetworkManager applet by default.
- Gaming includes PipeWire, WirePlumber, Vulkan tools, GameMode, MangoHud, VLC, Picom and the NetworkManager tray applet.
- The optional Steam/Lutris helper is exposed only in the Gaming menu and checks available RAM before proceeding.
- Intel's built-in Xorg `modesetting` driver is preferred; the legacy `xserver-xorg-video-intel` package is not included.

## Post-build testing checklist

1. Confirm `build-<edition>/*.iso` exists and check it with `sha256sum -c build-<edition>/SHA256SUMS.txt`.
2. Boot Lite in a VM with 2048 MiB RAM; boot Gaming with at least 4096 MiB RAM.
3. Check LightDM, Openbox, Tint2, Rofi, networking, audio, suspend/resume and shutdown.
4. Measure idle memory after login and again with Firefox open; record the VM configuration and results.
5. Do not describe the ISO as tested until those checks have actually been completed.

## Known limitations

- No disk installer, partitioner, secure-boot validation or first-run setup is included.
- Package availability and dependency resolution must be confirmed by an actual Trixie build.
- The 2 GB target is not a promise that heavy applications or many browser tabs will remain responsive.
- Gaming extras may require firmware, graphics drivers, account setup and repository components not covered by this project.

## Build without a local Linux machine

A manual GitHub Actions workflow is included at `.github/workflows/build-lite.yml`. See [`CLOUD-BUILD.md`](CLOUD-BUILD.md) for setup steps. It builds the Lite ISO on a GitHub-hosted Ubuntu VM and creates a draft release with the ISO, checksum and build log. This compiles the ISO but does not replace the 2 GB QEMU boot test.
