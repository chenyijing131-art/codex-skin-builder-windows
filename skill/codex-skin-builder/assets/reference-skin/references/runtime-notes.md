# Windows runtime notes

- Package: `codex-paimon-starlight-skin`.
- Supported host: Windows 10/11 with Windows PowerShell 5.1 or newer.
- The Microsoft Store/MSIX build currently runs its desktop shell from `ChatGPT.exe`; the installer discovers the active executable path and never writes under `C:\Program Files\WindowsApps`.
- Default CDP port: `9347`, bound to `127.0.0.1` only.
- Stable `prod` builds disable the main-window DevTools menu, so console injection is not a supported activation path.
- Activation requires explicit `-RestartExisting`. Microsoft Store/MSIX installations are relaunched with `IApplicationActivationManager` and the manifest-derived AUMID; directly executing the protected binary can fail with Access Denied.
- The renderer injector is idempotent and survives route changes and renderer reloads while its watcher is running.
- Runtime state is stored under `%LOCALAPPDATA%\CodexSkin\codex-paimon-starlight-skin` by default.
- Restore removes injected DOM/CSS; `-RestoreBaseTheme` restores only the owned desktop appearance keys; `-Uninstall` removes the two theme shortcuts and the installed skill directory.
- Node.js 18+ is resolved from an explicit override, `PATH`, or Codex's bundled workspace runtime cache.

## Overrides

The following environment variables exist for controlled installations and isolated QA:

- `CODEX_PAIMON_STARLIGHT_SKIN_NODE`
- `CODEX_PAIMON_STARLIGHT_SKIN_APP_PATH`
- `CODEX_PAIMON_STARLIGHT_SKIN_INSTALL_ROOT`
- `CODEX_PAIMON_STARLIGHT_SKIN_STATE_ROOT`
- `CODEX_PAIMON_STARLIGHT_SKIN_DESKTOP_DIR`
- `CODEX_PAIMON_STARLIGHT_SKIN_CONFIG_PATH`
