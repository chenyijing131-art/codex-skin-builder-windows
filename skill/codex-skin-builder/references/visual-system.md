# Visual system

## Asset plan

Create three production assets:

1. A wide clean background with no embedded words, controls, borders, logos, or watermark.
2. A transparent subject cutout with complete hair, ornaments, limbs, props, and soft antialiased edges.
3. A looped animated WebP at the same size as the background.

Use a 16:7 or similar hero ratio. Reserve the left 38–48% for native welcome copy. Place the main face in the upper-right safe zone and keep card text, title-bar controls, and composer clear.

## Subject lock

Record silhouette, proportions, face, eyes, hair/ears, costume, markings, props, outline style, and expression. Treat a small or watermarked attachment as identity reference only when instructed; do not ship it as the theme asset.

## Pop-out effect

Use the clean background on the hero surface and the transparent cutout on a separate pseudo-element. Let the head or ornament cross the upper hero boundary while the body remains behind the suggestion cards. Keep the cutout high resolution so it survives scaling.

## Palette

Define five roles: primary text, main surface, sidebar surface, accent/border, and semantic success/error. Dark themes should use quiet navy or charcoal work surfaces. Keep task content calmer than the hero. Translucent cards require independent readable label pills when artwork remains visible below them.

## Typography

Keep Chinese text crisp. Prefer Microsoft YaHei UI or the system UI font. Do not combine skew, gradient fill, heavy stroke, and large blur on glyphs. For a futuristic look, use solid high-contrast text plus small diamonds, lines, brackets, or tracking outside the glyph shape.

## Motion

- Prefer subtle 18–24 FPS WebP motion over a low-frame GIF.
- Keep camera movement below about 2%.
- Limit independent motion layers.
- Make falling particles larger or brighter without shortening duration when the user asks for impact but not speed.
- Disable nonessential animation under `prefers-reduced-motion`.

## Distribution rights

Do not imply that the repository license grants rights to third-party characters, brands, fonts, screenshots, or images. Keep those rights separate from the code license and warn before public release.
