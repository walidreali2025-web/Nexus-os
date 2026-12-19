#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
EDITION="${1:-lite}"

case "${EDITION}" in
  lite|gaming) ;;
  *) echo "Usage: sudo $0 [lite|gaming]" >&2; exit 2 ;;
esac

if [[ "${EUID}" -ne 0 ]]; then
  echo "ERROR: live-build needs root privileges. Run: sudo $0 ${EDITION}" >&2
  exit 1
fi

for command in lb tee sha256sum python3; do
  command -v "${command}" >/dev/null 2>&1 || {
    echo "ERROR: required host command not found: ${command}" >&2
    exit 1
  }
done

COMMON_DIR="${SCRIPT_DIR}/common"
EDITION_DIR="${SCRIPT_DIR}/editions/${EDITION}"
WORKDIR="${SCRIPT_DIR}/build-${EDITION}"
LOG_DIR="${SCRIPT_DIR}/logs"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
LOG_FILE="${LOG_DIR}/build-${EDITION}-${TIMESTAMP}.log"

mkdir -p "${LOG_DIR}"
exec > >(tee -a "${LOG_FILE}") 2>&1

printf '==> NEXUS OS Phase 1 build\nEdition: %s\nProject: %s\nWorkdir: %s\n' \
  "${EDITION}" "${SCRIPT_DIR}" "${WORKDIR}"

"${SCRIPT_DIR}/scripts/generate-assets.sh"
"${SCRIPT_DIR}/scripts/validate-project.sh"

# This path is generated from SCRIPT_DIR and a fixed edition name.
rm -rf -- "${WORKDIR}"
mkdir -p "${WORKDIR}"

(
  cd -- "${WORKDIR}"
  lb config \
    --mode debian \
    --distribution trixie \
    --architecture amd64 \
    --linux-flavours amd64 \
    --archive-areas "main contrib non-free non-free-firmware" \
    --binary-image iso-hybrid \
    --bootloaders "syslinux,grub-efi" \
    --iso-application "NEXUS OS ${EDITION^^}" \
    --iso-publisher "NEXUS OS Project" \
    --iso-volume "NEXUS_${EDITION^^}" \
    --bootappend-live "boot=live components quiet splash locales=en_US.UTF-8"

  mkdir -p config/package-lists config/includes.chroot config/hooks/live
  cp -a "${COMMON_DIR}/package-lists/." config/package-lists/
  cp -a "${EDITION_DIR}/." config/package-lists/
  cp -a "${COMMON_DIR}/includes.chroot/." config/includes.chroot/
  cp -a "${COMMON_DIR}/hooks/live/." config/hooks/live/
  mkdir -p config/includes.chroot/etc/nexus
  printf '%s\n' "${EDITION}" > config/includes.chroot/etc/nexus/edition

  echo "==> Running lb build..."
  lb build
)

shopt -s nullglob
ISOS=("${WORKDIR}"/*.iso)
if (( ${#ISOS[@]} == 0 )); then
  echo "ERROR: live-build finished without producing an ISO in ${WORKDIR}" >&2
  exit 1
fi
(
  cd -- "${WORKDIR}"
  sha256sum ./*.iso > SHA256SUMS.txt
  sha256sum -c SHA256SUMS.txt
)
echo "==> Build log: ${LOG_FILE}"
