---
name: codex-paimon-starlight-skin
description: Install, activate, verify, update, or restore Codex 派蒙星愿主题, a packaged Windows Codex desktop skin using loopback-only CDP and MSIX AUMID activation without modifying the installed app or app.asar.
---

# Codex 派蒙星愿主题

Use the PowerShell scripts in this package for Windows installation, activation, verification, and restore. Read `references/runtime-notes.md` before changing injection or launcher behavior and `references/qa-inventory.md` before release.

Preserve native Codex interactions, never edit files under `C:\Program Files\WindowsApps`, and require explicit `-RestartExisting` authorization before terminating Codex. Microsoft Store/MSIX builds must be launched with `IApplicationActivationManager` and their AUMID; never execute the protected `WindowsApps` binary directly. Bind CDP only to `127.0.0.1`.
