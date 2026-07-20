---
name: codex-skin-builder
description: Build, live-preview, refine, validate, and package distributable Windows Codex desktop skins from character images, screenshots, moodboards, webpages, or visual briefs. Use when Codex needs to create or update a custom Codex theme with a wide hero background, optional transparent character pop-out, WebP animation, dark or light UI palette, readable native controls, loopback-only CDP hot injection, no-restart iteration, MSIX/AUMID activation fallback, verification, restore, and a shareable skill ZIP without modifying the installed app or app.asar.
---

# Codex Windows Skin Builder

Build a real interactive skin package, not a full-window screenshot overlay. Preserve Codex's native DOM, text, buttons, sidebar, composer, menus, document preview, and task interactions.

## Required deliverables

Produce:

- A wide background image, transparent subject layer, and animated WebP.
- Theme CSS and idempotent renderer injection code.
- Windows install, hot-activate, verify, disable, restart-fallback, and restore scripts.
- `skin.json`, theme skill metadata, and concise user instructions.
- A complete folder and ZIP with one top-level directory.
- Static QA results plus live screenshot evidence when live access is authorized.

Use `assets/reference-skin/` as the known-good Windows runtime base. Scaffold with `scripts/scaffold_skin.py`; do not reconstruct CDP, WebSocket, MSIX activation, watcher, or restore logic from memory unless the installed Codex version makes the reference incompatible.

## Safety rules

- Never modify, unpack, replace, patch, re-sign, or redistribute the official Codex app or `app.asar`.
- Bind CDP to `127.0.0.1` only. Never expose the port to a LAN interface.
- Keep decorative nodes and title-bar glyph helpers `pointer-events: none`.
- Do not restart or terminate the active Codex window without explicit permission.
- Prefer hot injection when a valid Codex CDP endpoint is already reachable.
- Keep a one-command live cleanup and a full restore/uninstall path.
- Do not apply the main skin background to `initialRoute=/avatar-overlay`; keep the desktop pet surface transparent.
- Treat user images as references unless the user explicitly requests editing. Warn about third-party character, logo, image, and font rights before public distribution.

## Workflow

### 1. Inspect the brief and current UI

Inspect every supplied image at full resolution. Record the subject lock, palette, mood, required negative space, motion opportunities, and areas that must remain readable. If a live Codex window is available, capture the current UI and note its viewport, theme mode, routes, title-bar controls, cards, composer, menus, document preview, and avatar overlay.

Read [references/visual-system.md](references/visual-system.md) before generating or selecting artwork.

### 2. Create production assets

Use the available image-generation skill for raster generation or editing and read its instructions first.

Create:

- `background.png`: wide, clean, no text or UI chrome, with usable copy space.
- `cutout.png`: transparent high-resolution subject layer for the pop-out effect.
- `hero.webp`: looped animation matching the background dimensions, preferably 18–24 FPS for smooth subtle motion.

Do not ship a low-resolution user reference when the user says it is for identity only. Generate or source a clean production asset. Keep the subject out of critical native copy and control regions.

### 3. Scaffold a theme

Run with Python 3.10+:

```powershell
python scripts/scaffold_skin.py `
  --name "Codex 示例主题" `
  --slug "codex-example-skin" `
  --description "深色星际工作台主题" `
  --background "C:\path\background.png" `
  --cutout "C:\path\cutout.png" `
  --animated "C:\path\hero.webp" `
  --brand "示例 · 星舰导航" `
  --signature "欢迎进入你的专属工作台" `
  --ribbon "正在为你导航" `
  --output "C:\path\codex-example-skin"
```

Use a lowercase hyphen-case slug. The output directory must not exist. The scaffolder renames package ids, CSS/JS identifiers, state keys, environment variables, assets, scripts, shortcuts, and visible starter copy so generated skins do not share the reference theme identity.

### 4. Adapt the visual layer

Read [references/windows-runtime.md](references/windows-runtime.md) before changing runtime code.

- Anchor selectors to semantic hooks and verified geometry.
- Preserve native controls; style them instead of replacing them.
- Use separate background and cutout layers for a real pop-out composition.
- Keep cards translucent enough to reveal artwork while preserving contrast.
- Center icon SVGs mathematically inside their circles.
- Give icon and label rows explicit height and gap so they never overlap.
- Keep Chinese copy sharp. Put futuristic decoration around glyphs instead of blurring them.
- Improve Windows caption glyph contrast without adding a mismatched title-bar block.
- Change symbol size/glow independently from animation duration.
- Include `prefers-reduced-motion` fallbacks.

### 5. Iterate without restarting

Read [references/iteration-playbook.md](references/iteration-playbook.md).

When CDP is already active and verified as Codex, run the generated injector with `--once`. Reapply after material CSS/JS version changes. Capture a screenshot, inspect it visually, and query bounding boxes for exact alignment. Do not treat a boolean verifier as visual proof.

If CDP is unavailable, explain that a one-time authorized activation with `-RestartExisting` is required to open the loopback endpoint. Never repeatedly restart during visual iteration.

### 6. Validate and package

Read [references/release-qa.md](references/release-qa.md). Run:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/validate_skin.ps1 -SkinRoot "C:\path\codex-example-skin"
powershell -ExecutionPolicy Bypass -File scripts/package_skin.ps1 -SkinRoot "C:\path\codex-example-skin"
```

Verify task pages as well as home. Check menus, close buttons, project actions, title-bar controls, document previews, composer, narrow windows, reduced motion, avatar overlay, route changes, and cleanup.

## Bundled resources

- `scripts/scaffold_skin.py`: Create a renamed Windows skin from the verified runtime.
- `scripts/validate_skin.ps1`: Validate manifest paths, syntax, loopback safety, creator paths, and UI invariants.
- `scripts/package_skin.ps1`: Build a one-root ZIP and print SHA-256.
- `assets/reference-skin/`: Verified Paimon Windows runtime used as the scaffold base.
- `references/visual-system.md`: Artwork, cutout, layout, typography, motion, and rights guidance.
- `references/windows-runtime.md`: CDP, MSIX/AUMID, no-restart, cleanup, and fragile boundaries.
- `references/iteration-playbook.md`: Screenshot-driven refinement and common fixes.
- `references/release-qa.md`: Static, live, restore, packaging, and GitHub checks.
