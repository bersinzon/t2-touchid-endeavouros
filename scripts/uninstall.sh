#!/usr/bin/env bash
# Full removal:  sudo bash scripts/uninstall.sh
# Removes fingerprint from sudo/polkit, stops the bridge, removes the package and its config.
# macOS Touch ID is not touched (nothing here ever writes to the T2 / Secure Enclave).
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

bash "$HERE/2-after-reboot.sh" undo
systemctl disable --now kait2en-t2-touchid.service 2>/dev/null || true
pacman -Rns --noconfirm t2-touchid || true
# The package's remove hook strips its own block from system-local-login; make sure:
sed -i '/^# t2-touchid: begin$/,/^# t2-touchid: end$/d' /etc/pam.d/system-local-login
rm -rf /etc/kait2en
echo "Removed. fprintd/libfprint stay installed if something else needs them (pacman -Rns fprintd to drop)."
