# Release QA

## Static checks

- Parse `skin.json` as UTF-8 JSON and confirm every manifest path exists.
- Run `node --check` for `.js`, `.mjs`, and `.cjs` files.
- Parse every PowerShell script.
- Search for creator-specific absolute paths, temp paths, and credentials.
- Confirm `127.0.0.1` is used and no wildcard/LAN CDP binding appears.
- Confirm decorative chrome and caption helpers use `pointer-events: none`.
- Confirm avatar-overlay exclusion remains present.

## Media checks

- Background and animation share an aspect ratio.
- Cutout has transparency and enough resolution.
- Animated WebP loops with stable delay.
- Reduced motion uses a static image.
- No asset contains accidental text, watermark, or private UI data.

## Live checks

- Hero and four cards align without overflow.
- SVG centers match circle centers.
- Circle and label rows have visible separation.
- Task content, composer, menus, close buttons, project actions, title bar, and document previews remain readable.
- Narrow and maximized windows remain usable.
- Route changes and reloads do not duplicate nodes.
- Avatar overlay stays transparent.
- Cleanup removes root class, style, decorative nodes, object URLs, and watcher state.

## Package and GitHub

- ZIP has exactly one top-level folder and no absolute or traversal entries.
- Print SHA-256.
- Include the code license and a notice separating third-party asset rights.
- Do not publish screenshots containing private task names, user names, local paths, or messages.
- Keep the reusable builder separate from generated branded themes.
- Mark the project unofficial and not affiliated with or endorsed by OpenAI.
