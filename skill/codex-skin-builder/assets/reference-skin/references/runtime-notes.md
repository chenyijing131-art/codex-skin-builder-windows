# Windows runtime notes

- Package: `codex-paimon-starlight-skin`.
- Supported host: Windows 10/11 with Windows PowerShell 5.1 or newer.
- The Microsoft Store/MSIX build currently runs its desktop shell from `ChatGPT.exe`; the installer discovers the active executable path and never writes under `C:\Program Files\WindowsApps`.
- Default CDP port: `9347`, bound to `127.0.0.1` only.
- Stable `prod` builds disable the main-window DevTools menu, so console injection is not a supported activation path.
- Activation requires explicit `-RestartExisting`. Microsoft Store/MSIX installations are relaunched with `IApplicationActivationManager` and the manifest-derived AUMID; directly executing the protected binary can fail with Access Denied.
- The renderer injector is idempotent and survives route changes and renderer reloads while its watcher is running.
- Normal Codex launches do not inherit Electron CDP arguments. The optional guardian records explicit restart consent, starts at user logon through the current user's Run key, and repairs only an already-running unprotected Codex instance after a grace period. It never auto-opens a user-closed Codex instance.
- Runtime state is stored under `%LOCALAPPDATA%\CodexSkin\codex-paimon-starlight-skin` by default.
- Restore removes injected DOM/CSS; `-RestoreBaseTheme` restores only the owned desktop appearance keys; `-Uninstall` removes the two theme shortcuts and the installed skill directory.
- Restore also disables and removes the guardian Run entry before removing injected DOM/CSS.
- The desktop launcher names are explicit: `（启动／修复）` activates the theme, while `（关闭并恢复原版）` shows a confirmation before disabling the guardian and removing the theme. Legacy ambiguous `Restore` shortcuts are removed during install.
- The start/repair shortcut targets a locally compiled, short-lived C# launcher instead of a hidden PowerShell `.lnk`. The launcher uses the checked-in `launcher.cs`, serializes repeated clicks with a per-user mutex, starts the local PowerShell workflow with `RemoteSigned`, and exits after that workflow finishes; after verification, the workflow reactivates the packaged Codex AUMID so Windows brings the existing window forward without relying on `SetForegroundWindow`. The launcher is also registered in the current user's Start menu so the user can approve taskbar pinning through Windows.
- Activation locks record their owning PowerShell PID and start time. Locks older than two minutes without a matching owner are treated as stale and removed automatically.
- Node.js 18+ is resolved from an explicit override, `PATH`, or Codex's bundled workspace runtime cache.

## Overrides

The following environment variables exist for controlled installations and isolated QA:

- `CODEX_PAIMON_STARLIGHT_SKIN_NODE`
- `CODEX_PAIMON_STARLIGHT_SKIN_APP_PATH`
- `CODEX_PAIMON_STARLIGHT_SKIN_INSTALL_ROOT`
- `CODEX_PAIMON_STARLIGHT_SKIN_STATE_ROOT`
- `CODEX_PAIMON_STARLIGHT_SKIN_DESKTOP_DIR`
- `CODEX_PAIMON_STARLIGHT_SKIN_CONFIG_PATH`
