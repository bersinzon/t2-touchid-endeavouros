# How it works

## The chain

```
finger ─► T2 sensor ─► Secure Enclave (SEP, inside the T2) says "match: finger #N"
                │
                │  internal USB network link (CDC-NCM, Apple 05ac:8233,
                │  MAC ac:de:48:00:11:22, IPv6 link-local only)
                ▼
     t2-touchid daemon  (kait2en-t2-touchid.service, root)
                │  Unix socket /run/t2-touchid/fprint.sock (root-only, 0700)
                ▼
     fprintd + libfprint "virtual device with storage"   (stock, unpatched)
                │  D-Bus
                ▼
     pam_fprintd.so  ─►  sudo / polkit-1 / gdm-fingerprint (lock screen)
```

- **The T2 does all the fingerprint work.** Linux only receives a yes/no and which enrolled finger matched.
- **`fprintd` can't reach the T2 itself**: its systemd unit only allows Unix/netlink sockets, and the sensor is only reachable over IPv6.
  The daemon bridges that gap by pretending to be libfprint's *virtual* fingerprint reader.
- **The sensor is only armed while something is asking.** The daemon starts a match only when `fprintd` connects to its socket
  (= one authentication attempt). A finger touched at an idle moment can't be "saved" for a later `sudo`.
- **`fprintd` depends on the bridge** (`Requires=` drop-in). If the bridge is stopped, there is no fingerprint reader at all and PAM goes straight to the password.

## Files the package installs

| File | Purpose |
|---|---|
| `/usr/bin/t2-touchid` | the bridge daemon |
| `/usr/lib/systemd/system/kait2en-t2-touchid.service` | runs the daemon, reads `/etc/kait2en/t2-touchid.conf` |
| `/usr/lib/systemd/system/t2-touchid-network-setup.service` + `/usr/libexec/t2-touchid/network-setup` | finds the T2 USB network interface, rebinds `cdc_ncm` if it has no carrier, brings up the NM profile, waits for IPv6 link-local |
| `/usr/lib/NetworkManager/system-connections/t2-touchid.nmconnection` | NM profile **"Apple T2 Bridge"** (UUID `dcb4255f-9151-4fd4-af8e-05ea59a08ed7`): IPv4 disabled, IPv6 link-local |
| `/usr/lib/systemd/system/fprintd.service.d/kait2en-t2-touchid.conf` | points `fprintd` at the socket (`FP_VIRTUAL_DEVICE_STORAGE`) and ties it to the bridge |
| `/usr/share/kait2en/t2-touchid.conf` | config **template** (not used directly) |
| `/usr/share/dbus-1/system.d/org.kait2en.TouchId.conf` | D-Bus policy |

## What the setup scripts add on top

| Change | Why |
|---|---|
| Create `/etc/kait2en/t2-touchid.conf` from the template, set `T2_TOUCHID_BIND_USER=<you>` | The service's `EnvironmentFile` points there but the package doesn't create it → service won't start without it. The bind user makes the daemon link your macOS fingers to your Linux account automatically at start (no touch needed for that; the touch is still needed at every login). |
| Comment out the package's `pam_fprintd` line in `/etc/pam.d/system-local-login` (markers kept) | GDM's *password* login includes `system-local-login`; a fingerprint line there would make the password prompt wait for / compete with the sensor. GNOME already has a separate `gdm-fingerprint` PAM service. Keeping the `# t2-touchid: begin/end` markers stops the package's `post_upgrade` from re-adding the rule. |
| `-auth sufficient pam_fprintd.so timeout=10` at the top of `/etc/pam.d/sudo`, under marker `# t2-touchid sudo+polkit` | Fingerprint for `sudo`. `sufficient` = a match is enough, otherwise falls through to the unchanged password stack. The leading `-` makes PAM skip the line silently if the module is ever missing. |
| `/etc/pam.d/polkit-1` = marker + same line + copy of `/usr/lib/pam.d/polkit-1` | Same for admin pop-ups. `/etc` overrides `/usr/lib`, so the vendor file stays untouched. |

## Config (`/etc/kait2en/t2-touchid.conf`)

| Key | Value used | Meaning |
|---|---|---|
| `T2_TOUCHID_UID` | `auto` | **macOS** user id (501+) whose fingers are used. `auto` picks the first with fingers. Set a number only if several macOS users use Touch ID. |
| `T2_TOUCHID_FLAGS` | `0` | plain verify; other bits need macOS-only context |
| `T2_TOUCHID_BIND_USER` | your Linux user | auto-bind macOS fingers to this Linux account; `none` = bind manually with `fprintd-enroll -f <finger-name>` (one touch) |
| `T2_TOUCHID_SOCKET` | `/run/t2-touchid/fprint.sock` | socket shared with fprintd |

Finger names shown by `fprintd-list` (`right-index-finger`, …) are just labels. The T2 decides which finger matched.

## The before-first-unlock gate

The SEP keeps its biometric keybag locked until the **macOS account password** has unlocked it once since the **T2 itself** last powered on
(same idea as iOS "before first unlock"). Rebooting or shutting down Linux only makes the T2 sleep, so it stays unlocked.
A real power loss, battery fully drained, or a forced shutdown (holding the power button) resets the T2 → inventory reads empty →
no fingers on Linux until you log into macOS once. No Linux restart is needed afterwards; the bridge picks it up at the next prompt.

## Why this route (and not others)

| Option | Verdict |
|---|---|
| **arch-mact2 `t2-touchid` package** (used here) | Same repo as the `linux-t2` kernel, updated with `pacman -Syu`, stock fprintd/libfprint/PAM. |
| ShawnCockburn/touchid-cachyos | Own PKGBUILD + `t2-touchid-pam` helper; same daemon; conflicts with the arch-mact2 package (same name). |
| willconno/t2-touchid-arch | PKGBUILD + root `setup.sh`; same daemon. |
| macintog/t2touch, omarchy-t2-touchid | **Avoid.** Linux-side SEP enrolment; their README warns it can wipe macOS Touch ID/keychain on dual-boot. |
