#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ERRORS=0
fail() { echo "FAIL: $*" >&2; ERRORS=$((ERRORS + 1)); }
pass() { echo "OK  : $*"; }

REQUIRED_FILES=(
  README.md build.sh
  scripts/generate-assets.sh scripts/validate-project.sh
  common/package-lists/nexus-base.list.chroot
  editions/lite/nexus-lite.list.chroot
  editions/gaming/nexus-gaming.list.chroot
  common/hooks/live/0100-nexus-setup.hook.chroot
  common/includes.chroot/etc/lightdm/lightdm-gtk-greeter.conf
  common/includes.chroot/etc/skel/.config/openbox/autostart
  common/includes.chroot/etc/skel/.config/openbox/rc.xml
  common/includes.chroot/etc/skel/.config/openbox/menu.xml
  common/includes.chroot/etc/skel/.config/openbox/menu-lite.xml
  common/includes.chroot/etc/skel/.config/openbox/menu-gaming.xml
  common/includes.chroot/etc/skel/.config/tint2/tint2rc
  common/includes.chroot/etc/skel/.config/rofi/nexus.rasi
  common/includes.chroot/etc/skel/.config/picom/picom.conf
  common/includes.chroot/etc/skel/.config/xfce4/terminal/terminalrc
  common/includes.chroot/etc/skel/.local/share/nexus/install-gaming-extras.sh
  common/includes.chroot/usr/local/bin/nexus-rofi
  common/includes.chroot/usr/share/applications/nexus-rofi.desktop
  common/includes.chroot/usr/share/nexus/nexus-logo.svg
  common/includes.chroot/usr/share/plymouth/themes/nexus/nexus.plymouth
  common/includes.chroot/usr/share/plymouth/themes/nexus/nexus.script
)
for f in "${REQUIRED_FILES[@]}"; do
  if [[ -s "${ROOT_DIR}/${f}" ]]; then pass "present: ${f}"; else fail "missing/empty: ${f}"; fi
done

EXECUTABLE_FILES=(
  build.sh scripts/generate-assets.sh scripts/validate-project.sh
  common/hooks/live/0100-nexus-setup.hook.chroot
  common/includes.chroot/etc/skel/.config/openbox/autostart
  common/includes.chroot/etc/skel/.local/share/nexus/install-gaming-extras.sh
  common/includes.chroot/usr/local/bin/nexus-rofi
)
for f in "${EXECUTABLE_FILES[@]}"; do
  if [[ -x "${ROOT_DIR}/${f}" ]]; then pass "executable: ${f}"; else fail "not executable: ${f}"; fi
done

SHELL_FILES=(
  build.sh scripts/generate-assets.sh scripts/validate-project.sh
  common/hooks/live/0100-nexus-setup.hook.chroot
  common/includes.chroot/etc/skel/.config/openbox/autostart
  common/includes.chroot/etc/skel/.local/share/nexus/install-gaming-extras.sh
  common/includes.chroot/usr/local/bin/nexus-rofi
)
for f in "${SHELL_FILES[@]}"; do
  if bash -n "${ROOT_DIR}/${f}" 2>/dev/null; then pass "shell syntax: ${f}"; else fail "shell syntax: ${f}"; fi
done

XML_FILES=(
  common/includes.chroot/etc/skel/.config/openbox/rc.xml
  common/includes.chroot/etc/skel/.config/openbox/menu.xml
  common/includes.chroot/etc/skel/.config/openbox/menu-lite.xml
  common/includes.chroot/etc/skel/.config/openbox/menu-gaming.xml
  common/includes.chroot/usr/share/nexus/nexus-logo.svg
)
for f in "${XML_FILES[@]}"; do
  if python3 -c 'import sys,xml.etree.ElementTree as ET; ET.parse(sys.argv[1])' "${ROOT_DIR}/${f}"; then
    pass "XML: ${f}"
  else
    fail "XML: ${f}"
  fi
done

DESKTOP_FILE="${ROOT_DIR}/common/includes.chroot/usr/share/applications/nexus-rofi.desktop"
if grep -qx '\[Desktop Entry\]' "${DESKTOP_FILE}" && grep -qx 'Exec=/usr/local/bin/nexus-rofi' "${DESKTOP_FILE}"; then
  pass "NEXUS Rofi desktop entry"
else
  fail "NEXUS Rofi desktop entry"
fi
TINT2_RC="${ROOT_DIR}/common/includes.chroot/etc/skel/.config/tint2/tint2rc"
if grep -qx 'launcher_item_app = /usr/share/applications/nexus-rofi.desktop' "${TINT2_RC}"; then
  pass "Tint2 launcher points to desktop entry"
else
  fail "Tint2 launcher does not point to desktop entry"
fi
for f in \
  common/includes.chroot/etc/skel/.config/openbox/rc.xml \
  common/includes.chroot/etc/skel/.config/openbox/menu.xml \
  common/includes.chroot/etc/skel/.config/openbox/menu-lite.xml \
  common/includes.chroot/etc/skel/.config/openbox/menu-gaming.xml; do
  if grep -q 'rofi -show drun -theme ~/.config/rofi/nexus.rasi' "${ROOT_DIR}/${f}"; then
    pass "themed Rofi command: ${f}"
  else
    fail "missing themed Rofi command: ${f}"
  fi
done

PLYMOUTH_INI="${ROOT_DIR}/common/includes.chroot/usr/share/plymouth/themes/nexus/nexus.plymouth"
grep -qx 'ModuleName=script' "${PLYMOUTH_INI}" && pass "Plymouth script module" || fail "Plymouth script module"
grep -qx 'ScriptFile=/usr/share/plymouth/themes/nexus/nexus.script' "${PLYMOUTH_INI}" && pass "Plymouth script path" || fail "Plymouth script path"

BASE="${ROOT_DIR}/common/package-lists/nexus-base.list.chroot"
LITE="${ROOT_DIR}/editions/lite/nexus-lite.list.chroot"
GAMING="${ROOT_DIR}/editions/gaming/nexus-gaming.list.chroot"
if grep -Eq '^(pulseaudio|pipewire|pipewire-pulse|picom|vlc|network-manager-gnome|xserver-xorg-video-intel)$' "${BASE}"; then
  fail "edition-specific package leaked into common manifest"
else pass "common manifest separation"; fi
if grep -Eq '^(pipewire|pipewire-pulse|network-manager-gnome|picom)$' "${LITE}"; then
  fail "Gaming package leaked into Lite manifest"
else pass "Lite manifest separation"; fi
if grep -qx 'pulseaudio' "${GAMING}"; then fail "PulseAudio conflicts with Gaming PipeWire selection"; else pass "Gaming audio manifest"; fi

for png in \
  common/includes.chroot/usr/share/nexus/wallpaper.png \
  common/includes.chroot/usr/share/nexus/nexus-user.png \
  common/includes.chroot/usr/share/plymouth/themes/nexus/splash-logo.png; do
  if [[ -s "${ROOT_DIR}/${png}" ]] && python3 -c 'from PIL import Image; import sys; Image.open(sys.argv[1]).verify()' "${ROOT_DIR}/${png}"; then
    pass "PNG asset: ${png}"
  else
    fail "PNG asset missing/invalid: ${png} (run scripts/generate-assets.sh)"
  fi
done

if (( ERRORS > 0 )); then
  echo "Validation failed: ${ERRORS} issue(s)." >&2
  exit 1
fi
echo "Validation passed. (This is source validation, not an ISO build or boot test.)"
