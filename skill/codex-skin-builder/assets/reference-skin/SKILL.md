---
name: codex-paimon-starlight-skin
description: Install, activate, verify, update, or restore Codex 派蒙星愿主题, a packaged Windows Codex desktop skin using loopback-only CDP and MSIX AUMID activation without modifying the installed app or app.asar.
---

# Codex 派蒙星愿主题

Use the PowerShell scripts in this package for Windows installation, activation, verification, and restore. Read `references/runtime-notes.md` before changing injection or launcher behavior and `references/qa-inventory.md` before release.

Preserve native Codex interactions, never edit files under `C:\Program Files\WindowsApps`, and require explicit `-RestartExisting` authorization before terminating Codex. Microsoft Store/MSIX builds must be launched with `IApplicationActivationManager` and their AUMID; never execute the protected `WindowsApps` binary directly. Bind CDP only to `127.0.0.1`.

For users who explicitly want the skin to survive launches from the normal Codex icon, install the opt-in guardian with `scripts/install-guardian.ps1 -Port <port> -AllowRestart -StartNow`. The guardian never opens Codex after the user closes it; it only detects an already-running unprotected Codex instance, waits through a grace period, and performs one authorized AUMID relaunch. `restore-paimon-starlight-skin.ps1` disables the guardian before removing the theme.

For users who do not want a resident guardian or delayed restart, install without `-EnableGuardian` and pin the generated `Codex 派蒙星愿主题` Start menu entry to the taskbar. The entry targets the locally compiled short-lived launcher and starts the themed Codex path only when the user clicks it.
