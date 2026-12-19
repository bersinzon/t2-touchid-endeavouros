# Test log

## 2026-12-19 — MacBookPro16,1, EndeavourOS GNOME 51.2, linux-t2 7.3.9 — PASS

| Time | Step | Result |
|---|---|---|
| 18:32 | Downloaded and inspected `t2-touchid-0.1.0.r1028.g1cda9f9-1` from arch-mact2 (files, systemd units, `.INSTALL`, NM profile) | Nothing unexpected. Found: package doesn't create `/etc/kait2en/t2-touchid.conf`; its `.INSTALL` adds `pam_fprintd` to `system-local-login`. |
| — | Dry-ran all PAM edits on copies of the real files (install, neutralise, simulated upgrade, enable ×2, undo) | Idempotent; undo restores files byte-for-byte; simulated `post_upgrade` doesn't re-add the rule. |
| 18:37 | `sudo bash scripts/1-install.sh` | Installed `t2-touchid`, `fprintd` 1.94.5-2, `libfprint` 1.94.100-2; conf created with bind user; rule disabled; service enabled. |
| 18:38 | Reboot | Bridge started; "Apple T2 Bridge" connected on `enp4s0f1u1` (`fe80::aede:48ff:fe00:1122/64`); macOS uid 501 has 2 fingers → bound as right-index-finger, right-middle-finger. |
| 18:39 | `sudo bash scripts/2-after-reboot.sh` | Fingerprint added to `/etc/pam.d/sudo`, `/etc/pam.d/polkit-1` created. |
| 18:40 | `sudo -k; sudo true` in a new terminal | Finger down 18:40:03 → recognised finger 0 at 18:40:04 → command ran, no password. |
| after 18:40 | Super+L lock screen | Unlocked with fingerprint. |
| — | `bash scripts/check.sh` | `OVERALL: OK` |
| 19:05 | `pkexec true` (GNOME polkit admin dialog) | Dialog asked for finger 19:05:59 → recognised finger 0 at 19:06:01 → command ran as root, no password. |

Not tested yet: GDM first login after cold boot, behaviour after a forced shutdown (T05).
