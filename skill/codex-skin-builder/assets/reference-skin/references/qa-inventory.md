# Windows QA inventory

- Every PowerShell file parses under Windows PowerShell-compatible syntax.
- JavaScript syntax, manifest JSON, and all manifest paths pass.
- The PNG is wide RGB/RGBA; the animated WebP is 1890×832, has 24 frames, stable delay, and loop `0`.
- Reduced-motion mode selects the static PNG.
- The MSIX AUMID is derived from `AppxManifest.xml`, and the COM activation type compiles before any running Codex process is stopped.
- CDP is launched with `--remote-debugging-address=127.0.0.1`.
- Decorative injected elements keep `pointer-events: none`.
- Isolated install creates both `.lnk` shortcuts and a copied skill directory.
- Isolated restore removes both shortcuts, restores owned config keys, preserves unrelated post-install settings, and deletes only the validated test install root.
- The ZIP contains one top-level directory and no creator-machine absolute paths.
- Live app restart, injection, reload, and screenshot validation run only with explicit user authorization.
- Guardian installation requires explicit `-AllowRestart`, uses only the current user's Run key, waits through a launch grace period, does not auto-open a closed Codex instance, and is removed by restore.
- The close/restore desktop shortcut requires confirmation, ambiguous legacy shortcut names are removed, and stale activation locks are reclaimed only when no matching owner process exists.
- The native start launcher compiles from readable C# source, serializes repeated clicks, the start/repair shortcut no longer targets hidden PowerShell directly, successful verification reactivates the packaged AUMID for foreground focus, the Start menu entry is created, and uninstall removes that entry.
