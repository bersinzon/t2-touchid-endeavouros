#!/usr/bin/env bash
# Read-only health check. No sudo needed (journal lines need the user in group wheel/systemd-journal).
#   bash scripts/check.sh            human-readable
#   bash scripts/check.sh --json     one JSON object, for scripts and AI agents
set -uo pipefail
U="${USER}"

has_link=false;   ip -br link | grep -qi 'ac:de:48:00:11:22' && has_link=true
iface="$(ip -br link | awk 'tolower($0) ~ /ac:de:48:00:11:22/ {print $1; exit}')"
ll_ipv6=false;    [[ -n "$iface" ]] && ip -6 addr show dev "$iface" scope link 2>/dev/null | grep -q fe80 && ll_ipv6=true
pkg="$(pacman -Q t2-touchid 2>/dev/null | awk '{print $2}')"
conf=false;       [[ -f /etc/kait2en/t2-touchid.conf ]] && conf=true
bind_user="$(grep -s '^T2_TOUCHID_BIND_USER=' /etc/kait2en/t2-touchid.conf | cut -d= -f2)"
svc="$(systemctl is-active kait2en-t2-touchid.service 2>/dev/null)"
svc_en="$(systemctl is-enabled kait2en-t2-touchid.service 2>/dev/null)"
fingers="$(fprintd-list "$U" 2>/dev/null | grep -cE '^ - #')"
pam_sudo=false;   grep -qx '# t2-touchid sudo+polkit' /etc/pam.d/sudo 2>/dev/null && pam_sudo=true
pam_polkit=false; grep -qx '# t2-touchid sudo+polkit' /etc/pam.d/polkit-1 2>/dev/null && pam_polkit=true
pam_local_disabled=false; grep -q '^# disabled, GNOME uses gdm-fingerprint' /etc/pam.d/system-local-login 2>/dev/null && pam_local_disabled=true
gdm_fp="$(gsettings get org.gnome.login-screen enable-fingerprint-authentication 2>/dev/null || echo unknown)"
empty_inv=false;  journalctl -b -u kait2en-t2-touchid.service --no-pager 2>/dev/null | grep -qiE 'no enrolled|empty|locked' && empty_inv=true

ok=false
[[ $has_link == true && -n "$pkg" && $conf == true && "$svc" == active && "$fingers" -gt 0 ]] && ok=true

if [[ "${1:-}" == --json ]]; then
  printf '{"ok":%s,"t2_link":%s,"t2_iface":"%s","ipv6_link_local":%s,"package_version":"%s","config_present":%s,"bind_user":"%s","service_active":"%s","service_enabled":"%s","fingers_bound":%s,"pam_sudo":%s,"pam_polkit":%s,"pam_system_local_login_rule_disabled":%s,"gdm_fingerprint_setting":"%s","journal_mentions_empty_or_locked":%s}\n' \
    "$ok" "$has_link" "$iface" "$ll_ipv6" "$pkg" "$conf" "$bind_user" "$svc" "$svc_en" "${fingers:-0}" "$pam_sudo" "$pam_polkit" "$pam_local_disabled" "$gdm_fp" "$empty_inv"
  exit 0
fi

row(){ printf '%-38s %s\n' "$1" "$2"; }
row "T2 network link (ac:de:48:00:11:22)" "$has_link ${iface:+($iface)}"
row "IPv6 link-local on T2 link"          "$ll_ipv6"
row "t2-touchid package"                  "${pkg:-not installed}"
row "/etc/kait2en/t2-touchid.conf"        "$conf (bind user: ${bind_user:-?})"
row "kait2en-t2-touchid.service"          "$svc / $svc_en"
row "fingers bound to $U"                 "${fingers:-0}"
row "fingerprint in sudo PAM"             "$pam_sudo"
row "fingerprint in polkit PAM"           "$pam_polkit"
row "system-local-login rule disabled"    "$pam_local_disabled"
row "GDM fingerprint setting"             "$gdm_fp"
row "journal: empty/locked inventory"     "$empty_inv"
echo; $ok && echo "OVERALL: OK" || echo "OVERALL: NOT OK - see docs/TROUBLESHOOTING.md"
