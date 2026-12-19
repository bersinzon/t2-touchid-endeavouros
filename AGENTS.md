# Instructions for AI agents

Source of truth: `manifest.json` (setup steps, checks, tested configs, issue table T01–T17). Human docs: `README.md`, `docs/`.

## Rules

1. **Diagnose first, without root:** `bash scripts/check.sh --json`. Map failing fields to `manifest.json → issues[].detect`.
2. **You probably can't run `sudo`.** It needs an interactive TTY and the user's password. Give the user the exact command to run in their own terminal (issue T01). Never ask for the password, never use `sudo -S`, never write it to a file.
3. **Never enrol into the T2/Secure Enclave from Linux**, and never install `macintog/t2touch` or `omarchy-t2-touchid` (`manifest.json → do_not_use`). They can wipe macOS Touch ID.
4. **Don't remove the `# t2-touchid: begin` / `# t2-touchid: end` markers** in `/etc/pam.d/system-local-login` (T15).
5. **Keep the password path intact.** Any PAM line you add must be `-auth sufficient pam_fprintd.so …` placed before the existing stack. Tell the user to test in a new terminal while keeping one open.
6. **Don't install `ShawnCockburn/touchid-cachyos` alongside** the arch-mact2 package: same package name, they conflict.
7. If fingers are missing and the journal mentions an empty/locked inventory, the fix is a macOS login (T05), not reinstalling.
8. When a new machine or version is verified, append to `manifest.json → tested_configurations` and `docs/TEST-LOG.md`.

## Quick map

| Want | Do |
|---|---|
| Install | user runs `sudo bash scripts/1-install.sh`, reboots, runs `sudo bash scripts/2-after-reboot.sh` |
| Verify | `bash scripts/check.sh --json` → `ok: true`; user runs `sudo -k; sudo true` |
| Logs | `journalctl -b -u kait2en-t2-touchid -u t2-touchid-network-setup -u fprintd --no-pager` |
| Disable for sudo/polkit | `sudo bash scripts/2-after-reboot.sh undo` |
| Remove | `sudo bash scripts/uninstall.sh` |
