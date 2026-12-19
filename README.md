# T2 Touch ID on EndeavourOS (GNOME)

Use the Touch ID sensor of an Intel Mac with an Apple T2 chip for `sudo`, admin pop-ups (polkit)
and the GNOME lock screen on EndeavourOS / Arch Linux. The fingers you enrolled in **macOS** are used;
Linux never enrolls or changes anything on the T2, so macOS Touch ID keeps working.

**Status: working** (tested 2026-12-19 on a MacBookPro16,1, see [Tested on](#tested-on)).

> Machine-readable version of everything here: [`manifest.json`](manifest.json).
> Instructions for AI agents: [`AGENTS.md`](AGENTS.md).

---

## What works

| Where | Works | Notes |
|---|---|---|
| `sudo` in a terminal | ✅ | Finger first; Esc or 10 s timeout falls back to password |
| Admin pop-ups (polkit: software install, system settings) | ✅ | Same rule as `sudo`; tested with `pkexec true` |
| GNOME lock screen (Super+L) | ✅ | Uses GNOME's own `gdm-fingerprint` service |
| GNOME login after a reboot | ⚠️ | Finger may work, but type the password: the keyring (saved passwords, Wi-Fi keys) only unlocks with the password |
| Enrolling / changing fingers on Linux | ❌ | By design. Enroll in macOS |

## Requirements

- Intel Mac with a **T2** chip (2018–2020 models), dual-booting **macOS** (macOS must stay installed: it is where fingers are enrolled).
- At least one finger enrolled in macOS Touch ID.
- EndeavourOS / Arch with the **`linux-t2` kernel** and the **`[arch-mact2]` repo** enabled in `/etc/pacman.conf`.
- NetworkManager (the bridge talks to the T2 over its internal USB network link).
- A **real terminal** for the `sudo` steps (Claude Code's `!` prefix and other non-TTY shells can't ask for a password).

## Setup (3 steps, ~5 minutes)

```bash
git clone https://github.com/bersinzon/t2-touchid-endeavouros.git ~/t2-touchid-endeavouros
cd ~/t2-touchid-endeavouros

# 1. install + configure + enable the bridge (backs up PAM files to ./backup-<date>/)
sudo bash scripts/1-install.sh

# 2. reboot
reboot

# 3. check the bridge found your fingers, then turn on fingerprint for sudo + polkit
sudo bash scripts/2-after-reboot.sh
```

Then test **in a new terminal** (keep the old one open in case something is wrong):

```bash
sudo -k; sudo true      # touch the sensor
```

And lock the screen with **Super+L**: it should accept the finger.

Health check at any time (no sudo needed): `bash scripts/check.sh` (or `--json`).

## Undo

```bash
sudo bash scripts/2-after-reboot.sh undo   # fingerprint off for sudo + polkit, bridge stays
sudo bash scripts/uninstall.sh             # remove everything
```

## Things to know

- **After a power loss or forced shutdown** (holding the power button), Touch ID stops on Linux until you log into **macOS once**. Normal Linux reboots/shutdowns are fine. ([why](docs/HOW-IT-WORKS.md#the-before-first-unlock-gate))
- **Add or change fingers in macOS only**, then restart the bridge: `sudo systemctl restart kait2en-t2-touchid`.
- **Your password always still works** everywhere.
- **Never use** `macintog/t2touch` or `omarchy-t2-touchid`: they enroll from Linux and their README warns this can wipe macOS Touch ID / keychain on dual-boot machines.

More: [How it works](docs/HOW-IT-WORKS.md) · [Troubleshooting](docs/TROUBLESHOOTING.md) · [Test log](docs/TEST-LOG.md)

## Tested on

| | |
|---|---|
| Machine | MacBookPro16,1 (16-inch 2019), Intel Core i7-9750H |
| Firmware | 2103.160.2.0.0, iBridge (T2) 24.16.6005.0.0,0 |
| OS | EndeavourOS (rolling, 2026-12-19), GNOME 51.2, GDM 51.2 |
| Kernel | `linux-t2` 7.3.9.arch1-1 (arch-mact2) |
| Packages | `t2-touchid` 0.1.0.r1028.g1cda9f9-1, `fprintd` 1.94.5-2, `libfprint` 1.94.100-2, `pam` 1.7.3-1, `systemd` 262.2-1, `networkmanager` 1.58.1-3 |
| macOS | still installed on the same disk (APFS), 2 fingers enrolled |

Other T2 Macs (MacBookPro15,x/16,x, MacBookAir8,x/9,1, iMac Pro, Mac mini 2018, …) use the same T2 sensor path and *should* work,
but are untested here. If you try one, add a row to `manifest.json → tested_configurations`.

## Credits

The bridge itself is [KaiT2en's `t2-touchid`](https://github.com/kaiT2en/KaiT2en-Fedora) (GPL-3.0), packaged for Arch by the
[arch-mact2](https://github.com/NoaHimesaka1873/arch-mact2-mirror) project. This repo only contains setup scripts and documentation
around it. See also the [t2linux wiki](https://wiki.t2linux.org/).
