# Troubleshooting

Start with `bash scripts/check.sh` — every row below maps to one of its lines. IDs match `manifest.json → issues`.

| ID | Symptom | Cause | Fix |
|---|---|---|---|
| **T01** | `sudo: a terminal is required to read the password` | Command ran without a TTY (Claude Code `!` prefix, IDE task, cron) | Run it in a normal terminal window. Don't pipe your password into `sudo -S`. |
| **T02** | `1-install.sh`: *T2 network link not found* | `linux-t2` kernel not running, or T2 USB device not up | `uname -r` must end in `-t2`; `lsusb \| grep 05ac:8233`; reboot into the T2 kernel. |
| **T03** | `1-install.sh`: *package t2-touchid not found* | `[arch-mact2]` repo missing from `/etc/pacman.conf` | Add the repo (see t2linux wiki), `sudo pacman -Sy`. |
| **T04** | Service fails right away, log mentions `t2-touchid.conf` / env file | `/etc/kait2en/t2-touchid.conf` missing (package doesn't create it) | `sudo install -Dm644 /usr/share/kait2en/t2-touchid.conf /etc/kait2en/t2-touchid.conf`, set `T2_TOUCHID_BIND_USER`, restart service. |
| **T05** | `fprintd-list` shows no fingers, journal says inventory empty / SEP locked | T2 lost power (power loss, drained battery, forced shutdown) → before-first-unlock gate | Boot macOS, log in once with your password, boot back. No Linux reboot needed after. |
| **T06** | No fingers, journal fine, `T2_TOUCHID_BIND_USER=none` | Auto-bind off | Set your user in the conf and `sudo systemctl restart kait2en-t2-touchid`, or `fprintd-enroll -f right-index-finger` (one touch). |
| **T07** | `network-setup` errors: *interface not found / no carrier / no IPv6 link-local* | T2 link not managed or NM profile not active | `nmcli device set <iface> managed yes`; `nmcli connection up "Apple T2 Bridge"`; make sure no other NM profile or tool (e.g. a "Wired connection" with DHCP) grabs that interface; `sudo systemctl restart t2-touchid-network-setup kait2en-t2-touchid`. |
| **T08** | `sudo` hangs ~10 s before password prompt | Finger not touched (expected), or bridge can't reach sensor | Press **Esc** to skip to password. If it never accepts the finger: check T05/T07. |
| **T09** | GDM password prompt delayed / behaves oddly | Package's rule in `system-local-login` active (e.g. you skipped `1-install.sh`) | Comment out the `pam_fprintd` line between `# t2-touchid: begin/end` — keep the markers. |
| **T10** | Lock screen doesn't ask for finger | GNOME fingerprint setting off | `gsettings set org.gnome.login-screen enable-fingerprint-authentication true` (for GDM itself: `sudo -u gdm dbus-run-session gsettings set …`). |
| **T11** | After reboot, login asks for password even though finger works | Expected: GNOME keyring needs the password at first login | Type the password at first login; finger works for lock screen after. |
| **T12** | New finger added in macOS not recognised | Bind happens at daemon start | `sudo systemctl restart kait2en-t2-touchid`. |
| **T13** | Wrong macOS user's fingers / none with several macOS users | `T2_TOUCHID_UID=auto` picked another account | Set `T2_TOUCHID_UID=<macOS uid>` (`id -u` in macOS, 501+). |
| **T14** | Journal: `fprintd: Error receiving instruction data: Error on old connection, ignoring.` | fprintd restarted with a stale socket connection | Harmless; ignore. Seen in the successful test. |
| **T15** | After `pacman -Syu` fingerprint rule is back in `system-local-login` | Markers were removed | Keep the `# t2-touchid: begin/end` markers; the package only adds its rule when they're absent. |
| **T16** | Locked out of `sudo` | Should not happen: rule is `sufficient` with `-` prefix, password stack unchanged | Use the terminal you kept open, or `su`, or a TTY (Ctrl+Alt+F3) and run `2-after-reboot.sh undo`; PAM backups are in `backup-<date>/`. |
| **T17** | Touch ID broke after a macOS update | Possible T2 firmware (bridgeOS) protocol change | Check the daemon's journal and upstream (KaiT2en) issues; `pacman -Syu` for a newer `t2-touchid`. |

## Useful commands

```bash
bash scripts/check.sh                                     # overview
journalctl -b -u kait2en-t2-touchid -u t2-touchid-network-setup --no-pager
journalctl -b -u fprintd --no-pager
fprintd-list "$USER"
fprintd-verify                                            # test finger without sudo
nmcli -f DEVICE,STATE,CONNECTION device
sudo systemctl restart kait2en-t2-touchid
```

A healthy start looks like:

```
t2-touchid: watching /run/t2-touchid/fprint.sock for uid auto with flags 0x0
t2-touchid: BiometricKit session open
t2-touchid: macOS uid 501 has 2 enrolled finger(s), using it
t2-touchid: binding finger 0 to <user> as right-index-finger
t2-touchid: bound finger 0 to <user>
```

A successful `sudo`:

```
t2-touchid: fprintd is asking for a finger
t2-touchid: finger down
t2-touchid: match result: slot Some(0), 3244 bytes
t2-touchid: recognised finger 0, told fprintd
```
