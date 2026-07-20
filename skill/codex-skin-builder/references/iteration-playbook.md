# Iteration playbook

## Each visual round

1. Hot-apply the new version.
2. Capture the live viewport.
3. Inspect the screenshot at original resolution.
4. Measure affected rectangles and computed styles.
5. Change the smallest responsible selector.
6. Reapply without restart.
7. Verify home and normal task routes.

## Common fixes

### Distorted hero

Use `cover` or separate background/cutout layers. Never stretch a raster to both width and height. Match animation and still-image aspect ratios.

### Character feels trapped

Move the transparent cutout to a separate layer with controlled overflow and z-index. Keep cards above the body but below the head when appropriate.

### Cards hide artwork

Reduce card alpha and blur. Give labels their own light translucent pills and dark text. Do not make the whole card opaque merely to fix label contrast.

### Icon is not centered

Make the circle `position: relative`, place the SVG at `left: 50%`, `top: 50%`, and `translate(-50%, -50%)`, then measure center deltas. Both must be zero.

### Circle and label overlap

Use two explicit grid rows plus a real row gap. Do not rely on inherited transforms or accidental margins. Test the longest Chinese label.

### Title text is unclear

Use solid high-contrast text and minimal shadow. Put futuristic decoration in adjacent diamonds and thin light tracks rather than inside Chinese glyphs.

### Native buttons disappear

Test sidebar actions, close buttons, title-bar controls, document tabs, menus, and composer controls separately. Native title-bar symbols are outside normal DOM styling; use a pointer-transparent helper layer instead of changing the whole title-bar background.

### Desktop pet blocks the desktop

Skip and clean `initialRoute=/avatar-overlay`. Do not paint the main background into the pet window.

### Motion request is ambiguous

Separate speed, size, glow, density, frame rate, and sharpness. Preserve duration when the user asks for a more exaggerated symbol but says not to accelerate it.
