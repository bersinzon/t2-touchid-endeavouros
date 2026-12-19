#!/usr/bin/env bash
# Step 1 of 2: install and enable the T2 Touch ID bridge. Then reboot.
#   sudo bash scripts/1-install.sh
# Requires: Arch-based distro with the arch-mact2 repo enabled, a T2 Mac, run with sudo
# from a real terminal (sudo cannot ask for a password without a TTY).
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
USER_NAME="${SUDO_USER:-}"
[[ -n "$USER_NAME" && "$USER_NAME" != root ]] || { echo "run with sudo from your own account, not as root"; exit 1; }

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BK="$HERE/backup-$(date +%Y%m%d-%H%M%S)"
PAM_LOCAL=/etc/pam.d/system-local-login
RULE='auth      sufficient pam_fprintd.so timeout=5 max-tries=1'

echo "== preflight"
ip -br link | grep -qi 'ac:de:48:00:11:22' || { echo "T2 network link (MAC ac:de:48:00:11:22) not found, aborting"; exit 1; }
pacman -Si t2-touchid >/dev/null 2>&1 || { echo "package t2-touchid not found: enable the [arch-mact2] repo first"; exit 1; }

echo "== backing up PAM files to $BK"
mkdir -p "$BK"
cp -a /etc/pam.d/system-local-login /etc/pam.d/sudo "$BK/"
[[ -f /etc/pam.d/polkit-1 ]] && cp -a /etc/pam.d/polkit-1 "$BK/"
chown -R "$USER_NAME": "$BK"

echo "== installing t2-touchid (pulls fprintd, libfprint)"
pacman -S --needed --noconfirm t2-touchid

echo "== creating /etc/kait2en/t2-touchid.conf (the service needs it, the package does not create it)"
if [[ ! -f /etc/kait2en/t2-touchid.conf ]]; then
    install -D -m 644 /usr/share/kait2en/t2-touchid.conf /etc/kait2en/t2-touchid.conf
fi
sed -i "s/^T2_TOUCHID_BIND_USER=.*/T2_TOUCHID_BIND_USER=$USER_NAME/" /etc/kait2en/t2-touchid.conf
grep '^T2_TOUCHID_BIND_USER' /etc/kait2en/t2-touchid.conf

echo "== disabling the installer's fingerprint rule in $PAM_LOCAL"
# The package adds pam_fprintd to system-local-login, which GDM's *password* login
# also includes. GNOME has its own fingerprint login (gdm-fingerprint), so keep the
# password path clean. The begin/end markers stay, so package upgrades won't re-add it.
sed -i "/^# t2-touchid: begin\$/,/^# t2-touchid: end\$/ s/^${RULE}\$/# disabled, GNOME uses gdm-fingerprint: ${RULE}/" "$PAM_LOCAL"
cat "$PAM_LOCAL"

echo "== enabling the service (starts on next boot)"
systemctl enable kait2en-t2-touchid.service

echo
echo "Done. Reboot now. After rebooting run:  sudo bash $HERE/scripts/2-after-reboot.sh"
