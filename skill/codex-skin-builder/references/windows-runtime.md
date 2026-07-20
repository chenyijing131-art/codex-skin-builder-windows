# Windows runtime

## Architecture

1. The installer copies the skin to `%USERPROFILE%\.codex\skills\<slug>` and creates activation/restore shortcuts.
2. The restart fallback activates the Store package through its AUMID and opens CDP on `127.0.0.1:<port>`.
3. `injector.mjs` loads CSS, renderer code, animated background, static background, and transparent cutout.
4. CDP injects one style node and idempotent decorative nodes into Codex renderer targets.
5. A watcher reapplies after renderer reloads and route changes.
6. Avatar-overlay targets are cleaned and left transparent.
7. Restore removes injected state, stops the watcher, restores owned config values, and can uninstall the copied skin.

## No-restart rule

If a valid Codex CDP target responds, run the injector directly and never restart for iterative edits. Change the renderer version when cached assets or CSS need forced replacement.

If no endpoint exists, a renderer-only technique cannot create one. Ask for permission before a one-time restart with the packaged `-RestartExisting` path. Do not present repeated restarts as normal iteration.

## Fragile boundaries

- Store executable and process names can differ; preserve the package family/AUMID logic.
- The visible process can be named `ChatGPT` even when the package is Codex.
- Payloads can contain multi-megabyte WebP data URLs; preserve WebSocket framing and timeouts.
- DOM classes can change after updates. Prefer semantic hooks and verify screenshots.
- Windows caption buttons are native overlays. Use pointer-transparent helper glyphs when contrast cannot be changed from CSS; do not add a large mismatched background block.
- Multiple skins must not stack. Clean known previous state before applying a new one.

## Owned state

Use a unique slug for runtime keys, DOM ids/classes, CSS variables, environment variables, `%LOCALAPPDATA%\CodexSkin\<slug>`, shortcuts, and the installed skill directory. Restore only owned configuration and preserve unrelated changes.
