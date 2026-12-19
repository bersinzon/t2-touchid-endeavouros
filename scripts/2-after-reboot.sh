#!/usr/bin/env bash
# Step 2 of 2, after the reboot:  sudo bash scripts/2-after-reboot.sh
# Checks the bridge, then adds fingerprint to sudo and polkit (password still works).
# Undo with:                      sudo bash scripts/2-after-reboot.sh undo
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
USER_NAME="${SUDO_USER:-}"
[[ -n "$USER_NAME" && "$USER_NAME" != root ]] || { echo "run with sudo from your own account, not as root"; exit 1; }
LINE='-auth      sufficient  pam_fprintd.so timeout=10'
MARK='# t2-touchid sudo+polkit'

if [[ "${1:-}" == undo ]]; then
    sed -i "/^${MARK}\$/,+1d" /etc/pam.d/sudo
    if [[ -f /etc/pam.d/polkit-1 ]] && grep -qx "$MARK" /etc/pam.d/polkit-1; then rm /etc/pam.d/polkit-1; fi
    echo "fingerprint removed from sudo and polkit"; exit 0
fi

echo "== service status"
systemctl --no-pager --lines=0 status kait2en-t2-touchid.service || true
echo "== log since boot"
journalctl -b -u kait2en-t2-touchid.service -u t2-touchid-network-setup.service --no-pager | tail -25
echo "== fingers bound to $USER_NAME"
FINGERS="$(fprintd-list "$USER_NAME" 2>&1 || true)"; echo "$FINGERS"

if ! grep -q -E 'finger|thumb' <<<"$FINGERS" || grep -qi 'no fingers' <<<"$FINGERS"; then
    echo
    echo "No finger is bound yet, so sudo/polkit were NOT changed."
    echo "If the log says the inventory is empty: log into macOS once, boot back, and run this again."
    exit 1
fi

echo "== adding fingerprint to sudo"
grep -qx "$MARK" /etc/pam.d/sudo || sed -i "1a ${MARK}\n${LINE}" /etc/pam.d/sudo
echo "== adding fingerprint to polkit"
if [[ ! -f /etc/pam.d/polkit-1 ]]; then
    { echo "$MARK"; echo "$LINE"; cat /usr/lib/pam.d/polkit-1; } > /etc/pam.d/polkit-1
fi
head -3 /etc/pam.d/sudo
echo
echo "Done. Keep this terminal open and test in a NEW one:  sudo -k; sudo true"
echo "Touch the sensor, or press Esc / wait 10 s to type the password instead."
